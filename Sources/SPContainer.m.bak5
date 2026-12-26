#import "SPContainer.h"
#import <dlfcn.h>
#import <objc/message.h>
#import <errno.h>
#import <string.h>
#import <CoreFoundation/CoreFoundation.h>

typedef void *(*cq_create)(void);
typedef void (*cq_setclass)(void *, int);
typedef void (*cq_setids)(void *, void *);
typedef void (*cq_setgroups)(void *, void *);
typedef void (*cq_part)(void *, int);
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
static NSString *gDiag = @"";

@implementation SPContainer

+ (NSString *)group {
    if (gGroup) return gGroup;
    NSString *v = [[NSBundle mainBundle] objectForInfoDictionaryKey:@"FFWorseQueryAppGroup"];
    if (!v || ![v length]) v = @"group.7a995420c1f3befa.1";
    gGroup = v;
    return v;
}

+ (NSString *)lastDiag { return gDiag; }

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
        if (!dirs) { [dg appendFormat:@" scan=DENY"]; continue; }
        [dg appendFormat:@" scan=%lu", (unsigned long)dirs.count];
        for (NSString *u in dirs) {
            NSString *mp = [[base stringByAppendingPathComponent:u] stringByAppendingPathComponent:meta];
            NSDictionary *md = [NSDictionary dictionaryWithContentsOfFile:mp];
            if (!md) { [dg appendString:@" md=0"]; break; }
            NSString *ident = md[@"MCMMetadataIdentifier"];
            if ([ident isEqualToString:bundle]) return [base stringByAppendingPathComponent:u];
        }
    }
    return nil;
}

+ (NSString *)proxyPath:(NSString *)bundle diag:(NSMutableString *)dg {
    NSString *r = nil;
    @try {
        Class proxy = NSClassFromString(@"LSApplicationProxy");
        if (!proxy) { [dg appendString:@" ls=noclass"]; return nil; }
        id pr = ((id (*)(id, SEL, id))objc_msgSend)((id)proxy, @selector(applicationProxyForIdentifier:), bundle);
        if (!pr) { [dg appendString:@" ls=noproxy"]; return nil; }
        NSURL *u = ((id (*)(id, SEL))objc_msgSend)(pr, @selector(dataContainerURL));
        if ([u isKindOfClass:[NSURL class]]) r = u.path;
        [dg appendFormat:@" ls=%@", r ? @"path" : @"nil"];
    } @catch (NSException *e) {
        [dg appendFormat:@" ls=ex"];
    }
    return r;
}

+ (void)queryBundle:(NSString *)bundle diag:(NSMutableString *)dg fallback:(NSString **)fb {
    void *cm = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW);
    void *xp = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!cm || !xp) { [dg appendString:@" cq=dlopen"]; return; }

    cq_create create = (cq_create)dlsym(cm, "container_query_create");
    cq_setclass setclass = (cq_setclass)dlsym(cm, "container_query_set_class");
    cq_setids setids = (cq_setids)dlsym(cm, "container_query_set_identifiers");
    cq_setgroups setgroups = (cq_setgroups)dlsym(cm, "container_query_set_group_identifiers");
    cq_part setpart = (cq_part)dlsym(cm, "container_query_operation_set_part");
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
        [dg appendString:@" cq=syms"];
        return;
    }

    NSString *grp = [self group];
    struct { int useGroup; int cls; int part; } tries[6] = {
        {1, 0, 0}, {1, 0, 1}, {0, 2, 0}, {0, 2, 1}, {0, 1, 0}, {0, 3, 0}
    };

    for (int i = 0; i < 6; i++) {
        void *q = create();
        if (!q) continue;
        if (setpart) setpart(q, tries[i].part);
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
            if (activate) activate(obj);
            int cr = -2;
            if (gettoken && consume) {
                int te = 0;
                char *tok = gettoken(obj, &te);
                if (tok && tok[0]) { errno = 0; cr = consume(tok); }
            }
            char *p = getpath(obj);
            [dg appendFormat:@" cq%d=obj%d/%d", i, cr, qe];
            if (p && p[0] == '/') {
                NSString *s = [NSString stringWithUTF8String:p];
                if (!*fb) *fb = s;
                NSString *why = [self probe:s];
                if (!why) { [dg appendFormat:@" cq%d=W", i]; if (qfree) qfree(q); return; }
                [dg appendFormat:@" cq%d=%@", i, why];
            }
        } else {
            [dg appendFormat:@" cq%d=0/%d", i, qe];
        }
        if (qfree) qfree(q);
    }
}

+ (NSString *)dataPathForBundle:(NSString *)bundle error:(NSString **)error {
    if (!bundle) { if (error) *error = @"container: nobundle"; return nil; }
    NSMutableString *dg = [NSMutableString string];
    NSString *fb = nil;

    [dg appendFormat:@"ent(%@)", [self entitled:bundle]];
    [self queryBundle:bundle diag:dg fallback:&fb];

    if (!fb) {
        NSString *p = [self proxyPath:bundle diag:dg];
        if (p) fb = p;
    }
    if (!fb) {
        NSString *p = [self scanContainers:bundle diag:dg];
        if (p) { fb = p; [dg appendString:@" scan=hit"]; }
    }

    if (fb) {
        NSString *why = [self probe:fb];
        if (!why) { [dg appendString:@" WRITABLE"]; }
        else { [dg appendFormat:@" fb=%@", why]; }
    }
    gDiag = dg;
    NSLog(@"[SPC] %@ -> %@", bundle, dg);

    if (!fb) {
        if (error) *error = [NSString stringWithFormat:@"container: %@", dg];
        return nil;
    }
    return fb;
}

@end