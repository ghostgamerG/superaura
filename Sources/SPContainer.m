#import "SPContainer.h"
#import <xpc/xpc.h>
#import <dlfcn.h>

typedef int (*co_act)(void *);
typedef void *(*cq_create)(void);
typedef void (*cq_setclass)(void *, int);
typedef void (*cq_setids)(void *, xpc_object_t);
typedef void (*cq_flags)(void *, uint64_t);
typedef void *(*cq_single)(void *);
typedef char *(*co_path)(void *);
typedef void (*cq_free)(void *);
typedef xpc_object_t (*arr_create)(xpc_object_t *, size_t);
typedef void (*arr_append)(xpc_object_t, xpc_object_t);
typedef xpc_object_t (*str_create)(const char *);

@implementation SPContainer

+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error {
    void *cm = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW);
    void *xp = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!cm || !xp) { if (error) *error = @"dylib"; return nil; }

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
        if (error) *error = @"symbols";
        return nil;
    }

    void *q = create();
    if (!q) { if (error) *error = @"query"; return nil; }
    setclass(q, 2);
    xpc_object_t arr = acreate(NULL, 0);
    aappend(arr, screate(bundle.UTF8String));
    setids(q, arr);
    if (setflags) setflags(q, 2);

    NSString *out = nil;
    void *obj = single(q);
    if (!obj) {
        if (error) *error = @"not found";
    } else {
        if (activate) activate(obj);
        char *p = getpath(obj);
        if (p) out = [NSString stringWithUTF8String:p];
        else if (error) *error = @"no path";
    }
    if (qfree) qfree(obj ? q : q);
    return out;
}

@end
