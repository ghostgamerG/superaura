#import "SPContainer.h"
#import <xpc/xpc.h>
#import <dlfcn.h>
#import <limits.h>
#import <dispatch/dispatch.h>
#import <sys/fcntl.h>
#import <unistd.h>

typedef int (*consume_t)(const char *);
typedef xpc_connection_t (*create_t)(const char *, dispatch_queue_t, uint64_t);
typedef void (*send_t)(xpc_connection_t, xpc_object_t, dispatch_queue_t, void (^)(xpc_object_t));
typedef int (*dupfd_t)(xpc_object_t, const char *);

@implementation SPContainer

+ (void *)xpcLib {
    static void *h;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ h = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW); });
    return h;
}

+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error {
    __block NSString *path = nil;
    __block NSString *err = nil;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);

    void *h = [self xpcLib];
    if (!h) { if (error) *error = @"libxpc"; return nil; }
    create_t create = (create_t)dlsym(h, "xpc_connection_create_mach_service");
    send_t send = (send_t)dlsym(h, "xpc_connection_send_message_with_reply");
    dupfd_t dupfd = (dupfd_t)dlsym(h, "xpc_dictionary_dup_fd");
    if (!create || !send) { if (error) *error = @"symbols"; return nil; }

    xpc_connection_t conn = create("com.apple.mobile.house_arrest", NULL, 1);
    if (!conn) { if (error) *error = @"conn"; return nil; }
    xpc_connection_set_event_handler(conn, ^(xpc_object_t e) {});
    xpc_connection_resume(conn);

    xpc_object_t msg = xpc_dictionary_create(NULL, NULL, 0);
    xpc_dictionary_set_string(msg, "Command", "VendContainer");
    xpc_dictionary_set_string(msg, "Identifier", bundle.UTF8String);

    send(conn, msg, dispatch_get_global_queue(0, 0), ^(xpc_object_t reply) {
        if (xpc_get_type(reply) != XPC_TYPE_DICTIONARY) {
            err = @"no reply";
            dispatch_semaphore_signal(sem);
            return;
        }
        int status = (int)xpc_dictionary_get_int64(reply, "Status");
        if (status != 0) {
            err = [NSString stringWithFormat:@"status %d", status];
            dispatch_semaphore_signal(sem);
            return;
        }
        xpc_object_t ext = xpc_dictionary_get_value(reply, "SandboxExtension");
        if (ext && xpc_get_type(ext) == XPC_TYPE_DATA) {
            const char *tok = (const char *)xpc_data_get_bytes_ptr(ext);
            void *sh = dlopen("/usr/lib/system/libsystem_sandbox.dylib", RTLD_NOW);
            if (sh && tok) {
                consume_t fn = (consume_t)dlsym(sh, "sandbox_extension_consume");
                if (fn) fn(tok);
            }
        }
        if (dupfd) {
            int fd = dupfd(reply, "Data");
            if (fd >= 0) {
                char buf[PATH_MAX];
                if (fcntl(fd, F_GETPATH, buf) == 0) path = [NSString stringWithUTF8String:buf];
                close(fd);
            }
        }
        if (!path) err = @"no path";
        dispatch_semaphore_signal(sem);
    });

    dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, 6 * NSEC_PER_SEC));
    xpc_connection_cancel(conn);
    if (!path && error) *error = err ?: @"timeout";
    return path;
}

@end
