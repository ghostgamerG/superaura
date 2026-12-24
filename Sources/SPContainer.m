#import "SPContainer.h"
#import <xpc/xpc.h>
#import <dlfcn.h>
#import <limits.h>
#import <dispatch/dispatch.h>
#import <sys/fcntl.h>
#import <unistd.h>

typedef int (*consume_t)(const char *);
typedef xpc_connection_t (*fn_create)(const char *, dispatch_queue_t, uint64_t);
typedef void (*fn_seteh)(xpc_connection_t, void (^)(xpc_object_t));
typedef void (*fn_conn)(xpc_connection_t);
typedef xpc_object_t (*fn_dcreate)(const void *, const void *, size_t);
typedef void (*fn_setstr)(xpc_object_t, const char *, const char *);
typedef int64_t (*fn_geti64)(xpc_object_t, const char *);
typedef const void *(*fn_getdata)(xpc_object_t, const char *, size_t *);
typedef void (*fn_send)(xpc_connection_t, xpc_object_t, dispatch_queue_t, void (^)(xpc_object_t));
typedef int (*fn_dupfd)(xpc_object_t, const char *);

@implementation SPContainer

+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error {
    __block NSString *path = nil;
    __block NSString *err = nil;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);

    void *h = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!h) { if (error) *error = @"libxpc"; return nil; }
    fn_create create = (fn_create)dlsym(h, "xpc_connection_create_mach_service");
    fn_seteh seteh = (fn_seteh)dlsym(h, "xpc_connection_set_event_handler");
    fn_conn resume = (fn_conn)dlsym(h, "xpc_connection_resume");
    fn_conn cancel = (fn_conn)dlsym(h, "xpc_connection_cancel");
    fn_dcreate dcreate = (fn_dcreate)dlsym(h, "xpc_dictionary_create");
    fn_setstr setstr = (fn_setstr)dlsym(h, "xpc_dictionary_set_string");
    fn_geti64 geti64 = (fn_geti64)dlsym(h, "xpc_dictionary_get_int64");
    fn_getdata getdata = (fn_getdata)dlsym(h, "xpc_dictionary_get_data");
    fn_send send = (fn_send)dlsym(h, "xpc_connection_send_message_with_reply");
    fn_dupfd dupfd = (fn_dupfd)dlsym(h, "xpc_dictionary_dup_fd");
    if (!create || !seteh || !resume || !cancel || !dcreate || !setstr || !geti64 || !getdata || !send) {
        if (error) *error = @"symbols";
        return nil;
    }

    xpc_connection_t conn = create("com.apple.mobile.house_arrest", NULL, 1);
    if (!conn) { if (error) *error = @"conn"; return nil; }
    seteh(conn, ^(xpc_object_t e) {});
    resume(conn);

    xpc_object_t msg = dcreate(NULL, NULL, 0);
    setstr(msg, "Command", "VendContainer");
    setstr(msg, "Identifier", bundle.UTF8String);

    send(conn, msg, dispatch_get_global_queue(0, 0), ^(xpc_object_t reply) {
        int status = (int)geti64(reply, "Status");
        if (status != 0) {
            err = [NSString stringWithFormat:@"status %d", status];
            dispatch_semaphore_signal(sem);
            return;
        }
        size_t len = 0;
        const char *tok = (const char *)getdata(reply, "SandboxExtension", &len);
        if (tok && len > 0) {
            void *sh = dlopen("/usr/lib/system/libsystem_sandbox.dylib", RTLD_NOW);
            if (sh) {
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
    cancel(conn);
    if (!path && error) *error = err ?: @"timeout";
    return path;
}

@end
