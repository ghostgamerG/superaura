#import "SPContainer.h"
#import <dlfcn.h>
#import <objc/message.h>
#import <fcntl.h>
#import <unistd.h>
#import <errno.h>
#import <string.h>
#import <CoreFoundation/CoreFoundation.h>

typedef void *(*cq_create)(void);
typedef void (*cq_setclass)(void *, int);
typedef void (*cq_setids)(void *, void *);
typedef void (*cq_setgroups)(void *, void *);
typedef void (*cq_part)(void *, int);
typedef void (*cq_flags)(void *, uint64_t);
typedef void *(*cq_single)(void *);
typedef void (*cq_free)(void *);
typedef char *(*co_path)(void *);
typedef char *(*co_token)(void *, int *);
typedef int (*co_act)(void *);
typedef void *(*arr_create)(void *, size_t);
typedef void (*arr_append)(void *, void *);
typedef void *(*str_create)(const char *);
typedef int (*consume_t)(const char *);
typedef void *(*sec_self)(void *);
typedef void *(*sec_ent)(void *, CFStringRef, void *);

static NSString *gGroup;

@implementation SPContainer

+ (NSString *)group {
    if (gGroup) return gGroup;
    NSString *v = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"FFWorseQueryAppGroup"];
    if (!v || ![v length]) v = @"group.7a995420c1f3befa.1";
    gGroup = v;
    return v;
}

+ (CFStringRef)cfstr:(const char *)s {
    return CFStringCreateWithCString(NULL, s, kCFStringEncodingUTF8);
}

+ (NSString *)entitled:(NSString *)bundle {
    void *h = dlopen("/System/Library/Frameworks/Security.framework/Security", RTLD_NOW);
    if (!h) return @"nosym";
    sec_self create = (sec_self)dlsym(h, "SecTaskCreateFromSelf");
    sec_ent copy = (sec_ent)dlsym(h, "SecTaskCopyValueForEntitlement");
    if (!create || !copy) return @"nosym";
    void *task = create(NULL);
    if (!task) return @"notask";
    int ha = 0, grp = 0;
    CFStringRef k1 = [self cfstr:"com.apple.mobile.MobileHouseArrest"];
    CFStringRef k2 = [self cfstr:"com.apple.security.application-groups"];
    if (k1) {
        void *v = copy(task, k1, NULL);
        if (v) {
            if (CFGetTypeID(v) == CFBooleanGetTypeID()) ha = CFBooleanGetValue((CFBooleanRef)v) ? 1 : 0;
            CFRelease(v);
        }
        CFRelease(k1);
    }
    if (k2) {
        void *v = copy(task, k2, NULL);
        if (v) { grp = 1; CFRelease(v); }
        CFRelease(k2);
    }
    return [NSString stringWithFormat:@"ha=%d grp=%d", ha, grp];
}

+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error {
    if (!bundle) { if (error) *error = @"nobundle"; return nil; }
    void *cm = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW);
    void *xp = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!cm || !xp) { if (error) *error = @"dlopen"; return nil; }

    cq_create create = (cq_create)dlsym(cm, "container_query_create");
    cq_setclass setclass = (cq_setclass)dlsym(cm, "container_query_set_class");
    cq_setids setids = (cq_setids)dlsym(cm, "container_query_set_identifiers");
    cq_setgroups setgroups = (cq_setgroups)dlsym(cm, "container_query_set_group_identifiers");
    cq_part setpart = (cq_part)dlsym(cm, "container_query_operation_set_part");
    cq_flags setflags = (cq_flags)dlsym(cm, "container_query_operation_set_flags");
    cq_single single = (cq_single)dlsym(cm, "container_query_get_single_result");
    cq_free qfree = (cq_free)dlsym(cm, "container_query_free");
    co_path getpath = (co_path)dlsym(cm, "container_object_get_path");
    co_token gettoken = (co_token)dlsym(cm, "container_copy_sandbox_token");
    co_act activate = (co_act)dlsym(cm, "container_object_sandbox_extension_activate");
    arr_create acreate = (arr_create)dlsym(xp, "xpc_array_create");
    arr_append aappend = (arr_append)dlsym(xp, "xpc_array_append_value");
    str_create screate = (str_create)dlsym(xp, "xpc_string_create");
    void *sbx = dlopen("/usr/lib/system/libsystem_sandbox.dylib", RTLD_NOW);
    consume_t consume = sbx ? (consume_t)dlsym(sbx, "sandbox_extension_consume") : NULL;

    if (!create || !setclass || !setids || !single || !getpath || !acreate || !aappend || !screate) {
        if (error) *error = @"syms";
        return nil;
    }

    NSString *ent = [self entitled:bundle];
    NSLog(@"[SPC] start bundle=%@ %@", bundle, ent);

    NSString *grp = [self group];
    struct { int useGroup; int cls; int part; } tries[6] = {
        {1, 0, 0}, {1, 0, 1}, {0, 2, 0}, {0, 2, 1}, {0, 1, 0}, {0, 3, 0}
    };

    NSString *out = nil;
    for (int i = 0; i < 6 && !out; i++) {
        NSLog(@"[SPC] try i=%d g=%d c=%d p=%d", i, tries[i].useGroup, tries[i].cls, tries[i].part);
        void *q = create();
        if (!q) continue;
        if (setpart) setpart(q, tries[i].part);
        if (setflags) setflags(q, 0);
        void *arr = acreate(NULL, 0);
        if (arr) {
            void *sv = screate([(tries[i].useGroup ? grp : bundle) UTF8String]);
            if (sv) aappend(arr, sv);
        }
        if (tries[i].useGroup) {
            if (!setgroups || !arr) { if (qfree) qfree(q); continue; }
            setgroups(q, arr);
        } else {
            setclass(q, tries[i].cls);
            if (arr) setids(q, arr);
        }
        errno = 0;
        void *obj = single(q);
        int qe = errno;
        if (obj) {
            if (activate) { activate(obj); NSLog(@"[SPC] act i=%d", i); }
            if (gettoken && consume) {
                int te = 0;
                char *tok = gettoken(obj, &te);
                if (tok && tok[0]) {
                    errno = 0;
                    int r = consume(tok);
                    NSLog(@"[SPC] g=%d c=%d p=%d consume=%d errno=%d te=%d", tries[i].useGroup, tries[i].cls, tries[i].part, r, errno, te);
                } else {
                    NSLog(@"[SPC] g=%d c=%d p=%d notoken te=%d", tries[i].useGroup, tries[i].cls, tries[i].part, te);
                }
            }
            char *p = getpath(obj);
            NSLog(@"[SPC] g=%d c=%d p=%d obj=1 path=%s", tries[i].useGroup, tries[i].cls, tries[i].part, p ? p : "(null)");
            if (p && p[0] == '/') out = [NSString stringWithUTF8String:p];
        } else {
            NSLog(@"[SPC] g=%d c=%d p=%d obj=0 errno=%d", tries[i].useGroup, tries[i].cls, tries[i].part, qe);
        }
        if (qfree) qfree(q);
    }
    if (out) return out;

    @try {
        Class proxy = NSClassFromString(@"LSApplicationProxy");
        if (proxy) {
            id pr = ((id (*)(id, SEL, id))objc_msgSend)((id)proxy, @selector(applicationProxyForIdentifier:), bundle);
            if (pr) {
                NSURL *u = ((id (*)(id, SEL))objc_msgSend)(pr, @selector(dataContainerURL));
                if ([u isKindOfClass:[NSURL class]]) out = u.path;
            }
        }
    } @catch (NSException *e) {
        NSLog(@"[SPC] proxy ex %@", e.reason);
    }
    if (!out && error) *error = [NSString stringWithFormat:@"nopath %@", ent];
    return out;
}

@end