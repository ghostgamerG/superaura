#import "SPContainer.h"
#import <dlfcn.h>
#import <objc/message.h>
#import <errno.h>
#import <string.h>
#import <CoreFoundation/CoreFoundation.h>

typedef void *(*cq_create)(void);
typedef void (*cq_setclass)(void *, int);
typedef void (*cq_setgroups)(void *, void *);
typedef void (*cq_part)(void *, int);
typedef void (*cq_flags)(void *, uint64_t);
typedef void *(*cq_single)(void *);
typedef void (*cq_free)(void *);
typedef char *(*co_path)(void *);
typedef char *(*co_token)(void *, int *);
typedef int (*consume_t)(const char *);
typedef int (*release_t)(int);
typedef void *(*arr_create)(void *, size_t);
typedef void (*arr_append)(void *, void *);
typedef void *(*str_create)(const char *);
typedef void *(*sec_self)(void *);
typedef void *(*sec_ent)(void *, CFStringRef, void *);

static NSString *gDiag = @"";
static int gHandle = -1;

@implementation SPContainer

+ (NSString *)lastDiag { return gDiag; }

+ (NSArray *)ownGroups {
    NSMutableArray *a = [NSMutableArray array];
    void *h = dlopen("/System/Library/Frameworks/Security.framework/Security", RTLD_NOW);
    if (!h) return a;
    sec_self create = (sec_self)dlsym(h, "SecTaskCreateFromSelf");
    sec_ent copy = (sec_ent)dlsym(h, "SecTaskCopyValueForEntitlement");
    if (!create || !copy) return a;
    void *task = create(NULL);
    if (!task) return a;
    CFStringRef k = CFStringCreateWithCString(NULL, "com.apple.security.application-groups", kCFStringEncodingUTF8);
    void *v = copy(task, k, NULL);
    CFRelease(k);
    if (v) {
        if (CFGetTypeID(v) == CFArrayGetTypeID()) {
            CFArrayRef arr = (CFArrayRef)v;
            for (CFIndex i = 0; i < CFArrayGetCount(arr); i++) {
                CFStringRef s = CFArrayGetValueAtIndex(arr, i);
                if (!s || CFGetTypeID(s) != CFStringGetTypeID()) continue;
                char buf[256];
                if (CFStringGetCString(s, buf, sizeof buf, kCFStringEncodingUTF8)) {
                    [a addObject:[NSString stringWithUTF8String:buf]];
                }
            }
        }
        CFRelease(v);
    }
    return a;
}

+ (NSString *)proxyPath:(NSString *)bundle {
    NSString *r = nil;
    @try {
        Class proxy = NSClassFromString(@"LSApplicationProxy");
        if (!proxy) return nil;
        id pr = ((id (*)(id, SEL, id))objc_msgSend)((id)proxy, @selector(applicationProxyForIdentifier:), bundle);
        if (!pr) return nil;
        NSURL *u = ((id (*)(id, SEL))objc_msgSend)(pr, @selector(dataContainerURL));
        if ([u isKindOfClass:[NSURL class]]) r = u.path;
    } @catch (NSException *e) { }
    return r;
}

+ (NSString *)probe:(NSString *)dir {
    if (!dir) return @"nil";
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *docs = [dir stringByAppendingPathComponent:@"Documents"];
    BOOL isDir = NO;
    if (![fm fileExistsAtPath:docs isDirectory:&isDir] || !isDir) return @"nodocs";
    NSString *t = [docs stringByAppendingPathComponent:@".sp_probe"];
    if ([[@"x" dataUsingEncoding:NSUTF8StringEncoding] writeToFile:t atomically:YES]) {
        [fm removeItemAtPath:t error:NULL];
        return nil;
    }
    return [NSString stringWithFormat:@"nowrite(%d)", errno];
}

+ (NSString *)scanContainers:(NSString *)bundle diag:(NSMutableString *)dg {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSArray *bases = @[@"/private/var/mobile/Containers/Data/Application",
                       @"/private/var/containers/Data/Application"];
    NSString *meta = @".com.apple.mobile_container_manager.metadata.plist";
    for (NSString *base in bases) {
        NSArray *dirs = [fm contentsOfDirectoryAtPath:base error:NULL];
        if (!dirs) { [dg appendString:@" scan=DENY"]; continue; }
        [dg appendFormat:@" scan=%lu", (unsigned long)dirs.count];
        for (NSString *u in dirs) {
            NSString *mp = [[base stringByAppendingPathComponent:u] stringByAppendingPathComponent:meta];
            NSDictionary *md = [NSDictionary dictionaryWithContentsOfFile:mp];
            if (!md) continue;
            if ([md[@"MCMMetadataIdentifier"] isEqualToString:bundle]) {
                return [base stringByAppendingPathComponent:u];
            }
        }
    }
    return nil;
}

+ (NSString *)groupPath:(NSString *)group diag:(NSMutableString *)dg {
    void *cm = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW);
    void *xp = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!cm || !xp) return nil;
    cq_create create = (cq_create)dlsym(cm, "container_query_create");
    cq_setclass setclass = (cq_setclass)dlsym(cm, "container_query_set_class");
    cq_setgroups setgroups = (cq_setgroups)dlsym(cm, "container_query_set_group_identifiers");
    cq_part setpart = (cq_part)dlsym(cm, "container_query_operation_set_part");
    cq_single single = (cq_single)dlsym(cm, "container_query_get_single_result");
    cq_free qfree = (cq_free)dlsym(cm, "container_query_free");
    co_path getpath = (co_path)dlsym(cm, "container_object_get_path");
    arr_create acreate = (arr_create)dlsym(xp, "xpc_array_create");
    arr_append aappend = (arr_append)dlsym(xp, "xpc_array_append_value");
    str_create screate = (str_create)dlsym(xp, "xpc_string_create");
    if (!create || !setclass || !setgroups || !single || !getpath || !acreate || !aappend || !screate) return nil;
    void *q = create();
    if (!q) return nil;
    setclass(q, 7);
    if (setpart) setpart(q, 0);
    void *arr = acreate(NULL, 0);
    void *sv = screate([group UTF8String]);
    if (arr && sv) aappend(arr, sv);
    setgroups(q, arr);
    errno = 0;
    void *obj = single(q);
    int e = errno;
    NSString *p = nil;
    if (obj) {
        char *c = getpath(obj);
        if (c && c[0] == '/') p = [NSString stringWithUTF8String:c];
    } else {
        [dg appendFormat:@" gp=0/%d", e];
    }
    if (qfree) qfree(q);
    return p;
}

+ (BOOL)worseQuery:(NSString *)target group:(NSString *)group diag:(NSMutableString *)dg {
    NSString *gp = [self groupPath:group diag:dg];
    if (!gp) return NO;
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *lib = [gp stringByAppendingPathComponent:@"Library"];
    NSString *caches = [lib stringByAppendingPathComponent:@"Caches"];
    [fm createDirectoryAtPath:lib withIntermediateDirectories:YES attributes:nil error:NULL];
    [fm removeItemAtPath:caches error:NULL];
    if (![fm createSymbolicLinkAtPath:caches withDestinationPath:target error:NULL]) {
        [dg appendString:@" sym=fail"];
        [fm createDirectoryAtPath:caches withIntermediateDirectories:YES attributes:nil error:NULL];
        return NO;
    }
    void *cm = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW);
    void *xp = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    void *sbx = dlopen("/usr/lib/system/libsystem_sandbox.dylib", RTLD_NOW);
    cq_create create = (cq_create)dlsym(cm, "container_query_create");
    cq_setclass setclass = (cq_setclass)dlsym(cm, "container_query_set_class");
    cq_setgroups setgroups = (cq_setgroups)dlsym(cm, "container_query_set_group_identifiers");
    cq_part setpart = (cq_part)dlsym(cm, "container_query_operation_set_part");
    cq_flags setflags = (cq_flags)dlsym(cm, "container_query_operation_set_flags");
    cq_single single = (cq_single)dlsym(cm, "container_query_get_single_result");
    cq_free qfree = (cq_free)dlsym(cm, "container_query_free");
    co_token gettoken = (co_token)dlsym(cm, "container_copy_sandbox_token");
    consume_t consume = sbx ? (consume_t)dlsym(sbx, "sandbox_extension_consume") : NULL;
    release_t release = sbx ? (release_t)dlsym(sbx, "sandbox_extension_release") : NULL;
    arr_create acreate = (arr_create)dlsym(xp, "xpc_array_create");
    arr_append aappend = (arr_append)dlsym(xp, "xpc_array_append_value");
    str_create screate = (str_create)dlsym(xp, "xpc_string_create");

    BOOL ok = NO;
    void *q = (create && setgroups && single && gettoken && consume) ? create() : NULL;
    if (q) {
        setclass(q, 7);
        if (setpart) setpart(q, 3);
        if (setflags) {
            uint64_t flag = ([NSProcessInfo processInfo].operatingSystemVersion.majorVersion >= 27) ? (1ULL << 39) : (1ULL << 35);
            setflags(q, flag);
        }
        void *arr = acreate(NULL, 0);
        void *sv = screate([group UTF8String]);
        if (arr && sv) aappend(arr, sv);
        setgroups(q, arr);
        errno = 0;
        void *obj = single(q);
        int qe = errno;
        if (!obj) {
            [dg appendFormat:@" wq=0/%d", qe];
        } else {
            int te = 0;
            char *tok = gettoken(obj, &te);
            if (!tok || !tok[0]) {
                [dg appendFormat:@" tok=0/%d", te];
            } else {
                errno = 0;
                int h = consume(tok);
                [dg appendFormat:@" wq=%d/%d", h, errno];
                if (h >= 0) {
                    if (gHandle >= 0 && release) release(gHandle);
                    gHandle = h;
                    ok = YES;
                }
            }
        }
        if (qfree) qfree(q);
    } else {
        [dg appendString:@" wq=syms"];
    }
    [fm removeItemAtPath:caches error:NULL];
    [fm createDirectoryAtPath:caches withIntermediateDirectories:YES attributes:nil error:NULL];
    return ok;
}

+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error {
    if (!bundle) { if (error) *error = @"container: nobundle"; return nil; }
    NSMutableString *dg = [NSMutableString string];
    NSArray *groups = [self ownGroups];
    [dg appendFormat:@"grp=%lu", (unsigned long)groups.count];
    if (groups.count) [dg appendFormat:@"[%@]", [groups componentsJoinedByString:@" "]];

    NSString *ff = [self proxyPath:bundle];
    [dg appendFormat:@" ff=%@", ff ? @"ok" : @"nil"];

    if (ff && groups.count) {
        for (NSString *g in groups) {
            if (![self worseQuery:ff group:g diag:dg]) continue;
            NSString *why = [self probe:ff];
            [dg appendFormat:@" probe=%@", why ? why : @"W"];
            if (!why) { gDiag = dg; NSLog(@"[SPC] %@", dg); return ff; }
        }
    }
    if (!ff) {
        NSString *p = [self scanContainers:bundle diag:dg];
        if (p) { ff = p; [dg appendString:@" scan=hit"]; }
    }
    gDiag = dg;
    NSLog(@"[SPC] %@ -> %@", bundle, dg);
    if (!ff) { if (error) *error = [NSString stringWithFormat:@"container: %@", dg]; return nil; }
    return ff;
}

@end