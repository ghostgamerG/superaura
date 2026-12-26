#import "SPContainer.h"
#import <dlfcn.h>
#import <objc/message.h>
#import <errno.h>
#import <string.h>
#import <sys/stat.h>
#import <CoreFoundation/CoreFoundation.h>

typedef void *(*cq_create)(void);
typedef void (*cq_setclass)(void *, uint64_t);
typedef void (*cq_setgroups)(void *, void *);
typedef void (*cq_part)(void *, uint64_t);
typedef void (*cq_flags)(void *, uint64_t);
typedef void *(*cq_single)(void *);
typedef void (*cq_free)(void *);
typedef char *(*co_path)(void *);
typedef char *(*co_token)(void *);
typedef int64_t (*consume_t)(const char *);
typedef int (*release_t)(int64_t);
typedef void *(*arr_create)(void *, size_t);
typedef void (*arr_append)(void *, void *);
typedef void *(*str_create)(const char *);
typedef void *(*sec_self)(void *);
typedef void *(*sec_ent)(void *, CFStringRef, void *);

static NSString *gDiag = @"";
static int64_t gHandle = -1;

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

+ (void)clean:(NSString *)group {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *root = [fm containerURLForSecurityApplicationGroupIdentifier:group];
    if (!root) return;
    NSURL *c = [root URLByAppendingPathComponent:@"Library/Caches"];
    [fm removeItemAtURL:c error:NULL];
    [fm createDirectoryAtURL:c withIntermediateDirectories:NO attributes:nil error:NULL];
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

+ (BOOL)worseQuery:(NSString *)target group:(NSString *)group diag:(NSMutableString *)dg {
    struct stat st;
    if (lstat(target.fileSystemRepresentation, &st) != 0) { [dg appendString:@" noexist"]; return NO; }

    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *root = [fm containerURLForSecurityApplicationGroupIdentifier:group];
    if (!root) { [dg appendString:@" grp=nourl"]; return NO; }
    [fm createDirectoryAtURL:[root URLByAppendingPathComponent:@"Library"] withIntermediateDirectories:YES attributes:nil error:NULL];
    NSString *caches = [[root URLByAppendingPathComponent:@"Library/Caches"] path];

    void *mgr = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW | RTLD_LOCAL);
    if (!mgr) { [dg appendString:@" dl=0"]; return NO; }
    cq_create create = (cq_create)dlsym(mgr, "container_query_create");
    cq_setclass setclass = (cq_setclass)dlsym(mgr, "container_query_set_class");
    cq_setgroups setgroups = (cq_setgroups)dlsym(mgr, "container_query_set_group_identifiers");
    cq_flags setflags = (cq_flags)dlsym(mgr, "container_query_operation_set_flags");
    cq_part setpart = (cq_part)dlsym(mgr, "container_query_operation_set_part");
    cq_single single = (cq_single)dlsym(mgr, "container_query_get_single_result");
    cq_free qfree = (cq_free)dlsym(mgr, "container_query_free");
    co_token gettoken = (co_token)dlsym(mgr, "container_copy_sandbox_token");
    str_create screate = (str_create)dlsym(mgr, "xpc_string_create");
    consume_t consume = (consume_t)dlsym(RTLD_DEFAULT, "sandbox_extension_consume");
    if (!create || !setclass || !setgroups || !setflags || !setpart || !single || !qfree || !gettoken || !screate || !consume) {
        dlclose(mgr);
        [dg appendString:@" syms=0"];
        return NO;
    }

    void *q = create();
    if (!q) { dlclose(mgr); [dg appendString:@" q=0"]; return NO; }
    setclass(q, 7);
    void *ident = screate([group UTF8String]);
    if (ident) setgroups(q, ident);
    setpart(q, 3);
    uint64_t flag = ([NSProcessInfo processInfo].operatingSystemVersion.majorVersion >= 27) ? 0x0000008000000000ULL : 0x0000000800000000ULL;
    setflags(q, flag);

    [fm removeItemAtPath:caches error:NULL];
    if (![fm createSymbolicLinkAtPath:caches withDestinationPath:target error:NULL]) {
        qfree(q);
        dlclose(mgr);
        [dg appendString:@" sym=0"];
        [self clean:group];
        return NO;
    }

    errno = 0;
    void *res = single(q);
    int qe = errno;
    if (!res) {
        qfree(q);
        dlclose(mgr);
        [dg appendFormat:@" wq=-5/%d", qe];
        [self clean:group];
        return NO;
    }
    char *tok = gettoken(res);
    if (!tok) {
        qfree(q);
        dlclose(mgr);
        [dg appendString:@" tok=0"];
        [self clean:group];
        return NO;
    }
    errno = 0;
    int64_t h = consume(tok);
    int ce = errno;
    qfree(q);
    dlclose(mgr);
    [self clean:group];
    [dg appendFormat:@" wq=%lld/%d", h, ce];
    if (h < 0) return NO;
    if (gHandle >= 0) {
        release_t rel = (release_t)dlsym(RTLD_DEFAULT, "sandbox_extension_release");
        if (rel) rel(gHandle);
    }
    gHandle = h;
    return YES;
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