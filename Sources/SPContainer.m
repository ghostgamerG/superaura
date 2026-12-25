#import "SPContainer.h"
#import <xpc/xpc.h>
#import <dlfcn.h>
#import <objc/message.h>
#import <fcntl.h>
#import <unistd.h>
#import <errno.h>
#import <string.h>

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
typedef const char *(*fn_getstr)(xpc_object_t, const char *);
typedef void (*fn_send)(xpc_connection_t, xpc_object_t, dispatch_queue_t, void (^)(xpc_object_t));
typedef int (*fn_dupfd)(xpc_object_t, const char *);

@implementation SPContainer

+ (const char *)kindOf:(xpc_object_t)v {
    xpc_type_t t = xpc_get_type(v);
    if (t == XPC_TYPE_DICTIONARY) return "dict";
    if (t == XPC_TYPE_ARRAY) return "array";
    if (t == XPC_TYPE_STRING) return "str";
    if (t == XPC_TYPE_INT64) return "int";
    if (t == XPC_TYPE_UINT64) return "uint";
    if (t == XPC_TYPE_DATA) return "data";
    if (t == XPC_TYPE_BOOL) return "bool";
    if (t == XPC_TYPE_ERROR) return "err";
    if (t == XPC_TYPE_FD) return "fd";
    return "?";
}

+ (NSString *)keysOf:(xpc_object_t)d {
    NSMutableArray *a = [NSMutableArray array];
    if (xpc_get_type(d) != XPC_TYPE_DICTIONARY) return @"notdict";
    xpc_dictionary_apply(d, ^bool(const char *k, xpc_object_t v) {
        [a addObject:[NSString stringWithFormat:@"%s:%s", k, [self kindOf:v]]];
        return true;
    });
    return [a componentsJoinedByString:@","];
}

+ (NSString *)viaHouseArrest:(NSString *)bundle error:(NSString **)error {
    void *h = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!h) { if (error) *error = @"ha dlopen"; return nil; }

    fn_create create = (fn_create)dlsym(h, "xpc_connection_create_mach_service");
    fn_seteh seteh = (fn_seteh)dlsym(h, "xpc_connection_set_event_handler");
    fn_conn resume = (fn_conn)dlsym(h, "xpc_connection_resume");
    fn_conn cancel = (fn_conn)dlsym(h, "xpc_connection_cancel");
    fn_dcreate dcreate = (fn_dcreate)dlsym(h, "xpc_dictionary_create");
    fn_setstr setstr = (fn_setstr)dlsym(h, "xpc_dictionary_set_string");
    fn_geti64 geti64 = (fn_geti64)dlsym(h, "xpc_dictionary_get_int64");
    fn_getdata getdata = (fn_getdata)dlsym(h, "xpc_dictionary_get_data");
    fn_getstr getstr = (fn_getstr)dlsym(h, "xpc_dictionary_get_string");
    fn_send send = (fn_send)dlsym(h, "xpc_connection_send_message_with_reply");
    fn_dupfd dupfd = (fn_dupfd)dlsym(h, "xpc_dictionary_dup_fd");

    if (!create || !seteh || !resume || !dcreate || !setstr || !geti64 || !send) {
        if (error) *error = @"ha syms";
        return nil;
    }
    if (!dupfd) NSLog(@"[SPC] dupfd NULL");
    if (!getdata) NSLog(@"[SPC] getdata NULL");
    if (!getstr) NSLog(@"[SPC] getstr NULL");

    __block NSString *path = nil;
    __block NSString *err = nil;
    dispatch_semaphore_t sem = dispatch_semaphore_create(0);
    xpc_connection_t conn = create("com.apple.mobile.house_arrest", NULL, 1);
    if (!conn) { if (error) *error = @"ha conn"; return nil; }
    seteh(conn, ^(xpc_object_t e) {});
    resume(conn);

    xpc_object_t msg = dcreate(NULL, NULL, 0);
    setstr(msg, "Command", "VendContainer");
    setstr(msg, "Identifier", bundle.UTF8String);

    send(conn, msg, dispatch_get_global_queue(0, 0), ^(xpc_object_t reply) {
        if (xpc_get_type(reply) == XPC_TYPE_ERROR) {
            const char *d = xpc_dictionary_get_string(reply, XPC_ERROR_KEY_DESCRIPTION);
            err = [NSString stringWithFormat:@"ha xpcerr %s", d ? d : "?"];
            dispatch_semaphore_signal(sem); return;
        }
        NSLog(@"[SPC] reply keys: %@", [self keysOf:reply]);

        int status = (int)geti64(reply, "Status");
        if (status != 0) {
            err = [NSString stringWithFormat:@"ha status %d", status];
            dispatch_semaphore_signal(sem); return;
        }

        size_t len = 0;
        const char *tok = getdata ? (const char *)getdata(reply, "SandboxExtension", &len) : NULL;
        if (tok && len) {
            void *sh = dlopen("/usr/lib/system/libsystem_sandbox.dylib", RTLD_NOW);
            consume_t fn = sh ? (consume_t)dlsym(sh, "sandbox_extension_consume") : NULL;
            errno = 0;
            int r = fn ? fn(tok) : -99;
            NSLog(@"[SPC] consume=%d errno=%d", r, errno);
            if (r < 0 && !err) err = [NSString stringWithFormat:@"ha consume %d/%d", r, errno];
        } else {
            NSLog(@"[SPC] no SandboxExtension");
        }

        if (dupfd) {
            errno = 0;
            int fd = dupfd(reply, "Data");
            if (fd >= 0) {
                char buf[PATH_MAX];
                buf[0] = 0;
                if (fcntl(fd, F_GETPATH, buf) == 0 && buf[0]) path = [NSString stringWithUTF8String:buf];
                else NSLog(@"[SPC] F_GETPATH fail errno=%d", errno);
                close(fd);
            } else {
                NSLog(@"[SPC] dupfd fail errno=%d", errno);
            }
        }

        if (!path && getstr) {
            const char *s = getstr(reply, "Data");
            if (s && s[0] == '/') path = [NSString stringWithUTF8String:s];
        }
        if (!path && !err) err = @"ha nopath";
        dispatch_semaphore_signal(sem);
    });

    dispatch_semaphore_wait(sem, dispatch_time(DISPATCH_TIME_NOW, 5 * NSEC_PER_SEC));
    if (cancel) cancel(conn);
    if (path) NSLog(@"[SPC] HA OK %@", path);
    if (!path && error) *error = err ?: @"ha timeout";
    return path;
}

+ (NSString *)viaContainerQuery:(NSString *)bundle error:(NSString **)error {
    void *cm = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW);
    void *xp = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!cm || !xp) { if (error) *error = @"cq dlopen"; return nil; }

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

    if (!create || !setclass || !setids || !single || !getpath || !acreate || !aappend || !screate) {
        if (error) *error = @"cq syms";
        return nil;
    }

    NSString *out = nil;
    int classes[3] = {2, 1, 3};
    for (int ci = 0; ci < 3 && !out; ci++) {
        void *q = create();
        if (!q) continue;
        setclass(q, classes[ci]);
        if (setflags) setflags(q, 0);
        xpc_object_t arr = acreate(NULL, 0);
        aappend(arr, screate(bundle.UTF8String));
        setids(q, arr);
        errno = 0;
        void *obj = single(q);
        int qe = errno;
        if (obj) {
            int act = activate ? activate(obj) : -99;
            char *p = getpath(obj);
            NSLog(@"[SPC] cq class=%d act=%d errno=%d path=%s", classes[ci], act, qe, p ? p : "(null)");
            if (p) out = [NSString stringWithUTF8String:p];
        } else {
            NSLog(@"[SPC] cq class=%d obj=0 errno=%d", classes[ci], qe);
        }
        if (qfree) qfree(q);
    }
    if (!out && error) *error = @"cq nopath";
    return out;
}

+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error {
    NSString *e1 = nil;
    NSString *out = [self viaHouseArrest:bundle error:&e1];
    if (out) return out;

    NSString *e2 = nil;
    out = [self viaContainerQuery:bundle error:&e2];
    if (out) return out;

    Class proxy = NSClassFromString(@"LSApplicationProxy");
    if (proxy) {
        id p = ((id (*)(id, SEL, id))objc_msgSend)((id)proxy, @selector(applicationProxyForIdentifier:), bundle);
        if (p) {
            NSURL *u = ((id (*)(id, SEL))objc_msgSend)(p, @selector(dataContainerURL));
            if ([u isKindOfClass:[NSURL class]]) out = u.path;
        }
    }
    if (out) return out;
    if (error) *error = [NSString stringWithFormat:@"%@ | %@", e1 ?: @"-", e2 ?: @"-"];
    return nil;
}

@end