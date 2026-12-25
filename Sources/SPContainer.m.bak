#import "SPContainer.h"
#import <xpc/xpc.h>
#import <dlfcn.h>
#import <objc/message.h>

typedef int (*consume_t)(const char *);
typedef void *(*cq_create)(void);
typedef void (*cq_setclass)(void *, int);
typedef void (*cq_setids)(void *, xpc_object_t);
typedef void (*cq_flags)(void *, uint64_t);
typedef void *(*cq_single)(void *);
typedef char *(*co_path)(void *);
typedef int (*co_act)(void *);
typedef void (*cq_free)(void *);
typedef xpc_object_t (*arr_create)(xpc_object_t *, size_t);
typedef void (*arr_append)(xpc_object_t, xpc_object_t);
typedef xpc_object_t (*str_create)(const char *);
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

+ (NSString *)viaHouseArrest:(NSString *)bundle error:(NSString **)error {
    void *h = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!h) return nil;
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
    if (!create || !seteh || !resume || !dcreate || !setstr || !geti64 || !send) return nil;

    __block NSString *path = nil;
    __block NSString *err = nil;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    xpc_connection_t conn = create("com.apple.mobile.house_arrest", NULL, 1);
    if (!conn) { if (error) *error = @"conn"; return nil; }
    seteh(conn, ^(xpc_object_t e) {});
    resume(conn);
    xpc_object_t msg = dcreate(NULL, NULL, 0);
    setstr(msg, "Command", "VendContainer");
    setstr(msg, "Identifier", bundle.UTF8String);
    send(conn, msg, dispatch_get_global_queue(0, 0), ^(xpc_object_t reply) {
        int status = (int)geti64(reply, "Status");
        if (status != 0) { err = [NSString stringWithFormat:@"ha %d", status]; dispatch_semaphore_signal(sem); return; }
        size_t len = 0;
        const char *tok = (const char *)getdata(reply, "SandboxExtension", &len);
        if (tok && len) {
            void *sh = dlopen("/usr/lib/system/libsystem_sandbox.dylib", RTLD_NOW);
            if (sh) { consume_t fn = (consume_t)dlsym(sh, "sandbox_extension_consume"); if (fn) fn(tok); }
        }
        if (dupfd) {
            int fd = dupfd(reply, "Data");
            if (fd >= 0) {
                char buf[4096];
                if (fcntl(fd, F_GETPATH, buf) == 0) path = [NSString stringWithUTF8String:buf];
                close(fd);
            }
        }
        if (!path) err = @"ha nopath";
        dispatch_semaphore_signal(sem);
    });
    dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC));
    if (cancel) cancel(conn);
    if (!path && error) *error = err ?: @"ha timeout";
    return path;
}

+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error {
    NSString *out = [self viaHouseArrest:bundle error:error];
    if (out) return out;

    void *cm = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW);
    void *xp = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (cm && xp) {
        cq_create create = (cq_create)dlsym(cm, "container_query_create");
        cq_setclass setclass = (cq_setclass)dlsym(cm, "container_query_set_class");
        cq_setids setids = (cq_setids)dlsym(cm, "container_query_set_identifiers");
        cq_flags setflags = (cq_flags)dlsym(cm, "container_query_operation_set_flags");
        cq_single single = (cq_single)dlsym(cm, "container_query_get_single_result");
        co_path getpath = (co_path)dlsym(cm, "container_object_get_path");
        co_act activate = (co_act)dlsym(cm, "container_object_sandbox_extension_activate");
        cq_free qfree = (cq_free)dlsym(cm, "container_query_free");
        arr_create acreate = (arr_create)dlsym(xp, "xpc_array_create");
        arr_append aappend = (arr_append)dlsym(xp, "xpc_array_append_value");
        str_create screate = (str_create)dlsym(xp, "xpc_string_create");
        if (create && setclass && setids && single && getpath && acreate && aappend && screate) {
            int classes[3] = {2, 1, 3};
            for (int ci = 0; ci < 3 && !out; ci++) {
                void *q = create();
                if (!q) continue;
                setclass(q, classes[ci]);
                xpc_object_t arr = acreate(NULL, 0);
                aappend(arr, screate(bundle.UTF8String));
                setids(q, arr);
                void *obj = single(q);
                if (obj) {
                    if (activate) activate(obj);
                    char *p = getpath(obj);
                    if (p) out = [NSString stringWithUTF8String:p];
                }
                if (qfree) qfree(q);
            }
        }
    }
    if (out) return out;

    Class proxy = NSClassFromString(@"LSApplicationProxy");
    if (proxy) {
        id p = ((id (*)(id, SEL, id))objc_msgSend)((id)proxy, @selector(applicationProxyForIdentifier:), bundle);
        if (p) {
            NSURL *u = ((id (*)(id, SEL))objc_msgSend)(p, @selector(dataContainerURL));
            if ([u isKindOfClass:[NSURL class]]) out = u.path;
        }
    }
    if (!out && error && !*error) *error = @"none";
    return out;
}

@end
