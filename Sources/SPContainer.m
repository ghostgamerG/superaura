#import "SPContainer.h"
#import <xpc/xpc.h>
#import <dlfcn.h>
#import <limits.h>
#import <dispatch/dispatch.h>
#import <sys/fcntl.h>
#import <unistd.h>

typedef int (*consume_t)(const char *);

extern int xpc_dictionary_dup_fd(xpc_object_t xdict, const char *key);
extern xpc_connection_t xpc_connection_create_mach_service(const char *name, dispatch_queue_t targetq, uint64_t flags);

@implementation SPContainer

+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error {
    __block NSString *path = nil;
    __block NSString *err = nil;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);

    xpc_connection_t conn = xpc_connection_create_mach_service("com.apple.mobile.house_arrest", NULL, 1);
    xpc_connection_set_event_handler(conn, ^(xpc_object_t e) {});
    xpc_connection_resume(conn);

    xpc_object_t msg = xpc_dictionary_create(NULL, NULL, 0);
    xpc_dictionary_set_string(msg, "Command", "VendContainer");
    xpc_dictionary_set_string(msg, "Identifier", bundle.UTF8String);

    xpc_connection_send_message_with_reply(conn, msg, dispatch_get_global_queue(0, 0), ^(xpc_object_t reply) {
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
            void *h = dlopen("/usr/lib/system/libsystem_sandbox.dylib", RTLD_NOW);
            if (h) {
                consume_t fn = (consume_t)dlsym(h, "sandbox_extension_consume");
                if (fn && tok) fn(tok);
            }
        }
        int fd = xpc_dictionary_dup_fd(reply, "Data");
        if (fd >= 0) {
            char buf[PATH_MAX];
            if (fcntl(fd, F_GETPATH, buf) == 0) path = [NSString stringWithUTF8String:buf];
            close(fd);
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




