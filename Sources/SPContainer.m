#import "SPContainer.h"
#import "Hotd0gShim.h"
#import <dlfcn.h>
#import <objc/message.h>
#import <errno.h>
#import <string.h>
#import <sys/stat.h>
#import <sys/mount.h>
#import <sys/sysctl.h>
#import <stdlib.h>
#import <CoreFoundation/CoreFoundation.h>

extern ssize_t fsgetpath(char *, size_t, fsid_t *, uint64_t);

typedef void *(*cq_create)(void);
typedef void (*cq_setclass)(void *, uint64_t);
typedef void (*cq_setgroups)(void *, void *);
typedef void (*cq_part)(void *, uint64_t);
typedef void (*cq_flags)(void *, uint64_t);
typedef void *(*cq_single)(void *);
typedef void (*cq_free)(void *);
typedef char *(*co_path)(void *);
typedef int64_t (*consume_t)(const char *);
typedef int (*release_t)(int64_t);
typedef void *(*str_create)(const char *);
typedef void *(*sec_self)(void *);
typedef void *(*sec_ent)(void *, CFStringRef, void *);

static NSString *gDiag = @"";
static int64_t gHandle = -1;
static uint64_t gFlag = 0;
static NSString *gGood = nil;

@implementation SPContainer

+ (NSString *)lastDiag { return gDiag; }

+ (void)loadLS {
    static BOOL done = NO;
    if (done) return;
    done = YES;
    dlopen("/System/Library/Frameworks/MobileCoreServices.framework/MobileCoreServices", RTLD_NOW);
    dlopen("/System/Library/PrivateFrameworks/MobileCoreServices.framework/MobileCoreServices", RTLD_NOW);
    dlopen("/System/Library/Frameworks/CoreServices.framework/CoreServices", RTLD_NOW);
}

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

+ (NSString *)proxyPath:(NSString *)bundle diag:(NSMutableString *)dg {
    [self loadLS];
    NSString *r = nil;
    @try {
        id pr = nil;
        Class proxy = NSClassFromString(@"LSApplicationProxy");
        if (proxy) {
            pr = ((id (*)(id, SEL, id))objc_msgSend)((id)proxy, @selector(applicationProxyForIdentifier:), bundle);
        }
        if (!pr) {
            Class ws = NSClassFromString(@"LSApplicationWorkspace");
            if (ws) {
                id w = ((id (*)(id, SEL))objc_msgSend)((id)ws, @selector(defaultWorkspace));
                if (w) pr = ((id (*)(id, SEL, id))objc_msgSend)(w, @selector(applicationProxyForIdentifier:), bundle);
            }
        }
        if (!pr) {
            Class ws = NSClassFromString(@"LSApplicationWorkspace");
            if (ws) {
                id w = ((id (*)(id, SEL))objc_msgSend)((id)ws, @selector(defaultWorkspace));
                if (w) pr = ((id (*)(id, SEL, id))objc_msgSend)(w, @selector(applicationProxyForIdentifier:), bundle);
            }
        }
        if (!pr) { [dg appendString:@" ls=noproxy"]; return nil; }
        NSURL *u = ((id (*)(id, SEL))objc_msgSend)(pr, @selector(dataContainerURL));
        if ([u isKindOfClass:[NSURL class]]) r = u.path;
    } @catch (NSException *e) {
        [dg appendString:@" ls=ex"];
    }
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

+ (BOOL)isRunning:(NSString *)bundle {
    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_ALL, 0};
    size_t sz = 0;
    if (sysctl(mib, 4, NULL, &sz, NULL, 0) != 0) return NO;
    struct kinfo_proc *pp = malloc(sz);
    if (!pp) return NO;
    if (sysctl(mib, 4, pp, &sz, NULL, 0) != 0) { free(pp); return NO; }
    int cnt = (int)(sz / sizeof(struct kinfo_proc));
    BOOL found = NO;
    for (int i = 0; i < cnt; i++) {
        char *nm = pp[i].kp_proc.p_comm;
        if (!nm) continue;
        if (strstr(nm, "FreeFire") || strstr(nm, "freefire")) { found = YES; break; }
    }
    free(pp);
    return found;
}

+ (void)clean:(NSString *)group {
    NSFileManager *fm = [NSFileManager defaultManager];
    NSURL *root = [fm containerURLForSecurityApplicationGroupIdentifier:group];
    if (!root) return;
    NSURL *c = [root URLByAppendingPathComponent:@"Library/Caches"];
    [fm removeItemAtURL:c error:NULL];
    [fm createDirectoryAtURL:c withIntermediateDirectories:NO attributes:nil error:NULL];
}

+ (NSArray *)inodeScan:(NSMutableString *)dg {
    NSMutableArray *out = [NSMutableArray array];
    const char *base = "/private/var/mobile/Containers/Data/Application";
    struct statfs sfs;
    if (statfs(base, &sfs) != 0) { [dg appendString:@" is=statfs"]; return out; }
    uint64_t cap = 400000;
    NSString *seed = [NSTemporaryDirectory() stringByAppendingPathComponent:@"sp_seed"];
    [@"x" writeToFile:seed atomically:YES encoding:NSUTF8StringEncoding error:NULL];
    struct stat st;
    if (stat(seed.fileSystemRepresentation, &st) == 0 && st.st_ino > 0) cap = (uint64_t)st.st_ino + 20000;
    size_t bl = strlen(base);
    char buf[1024];
    for (uint64_t ino = 1; ino <= cap && out.count < 2000; ino++) {
        ssize_t n = fsgetpath(buf, sizeof buf, &sfs.f_fsid, ino);
        if (n <= 0) continue;
        if (strncmp(buf, base, bl) != 0) continue;
        if (strchr(buf + bl + 1, '/') != NULL) continue;
        [out addObject:[NSString stringWithUTF8String:buf]];
    }
    [dg appendFormat:@" is=%lu", (unsigned long)out.count];
    return out;
}

+ (BOOL)worseQuery:(NSString *)target group:(NSString *)group diag:(NSMutableString *)dg {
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
    str_create screate = (str_create)dlsym(mgr, "xpc_string_create");
    typedef char *(*tok_t)(void *);
    tok_t gettoken = (tok_t)dlsym(mgr, "container_copy_sandbox_token");
    consume_t consume = (consume_t)dlsym(RTLD_DEFAULT, "sandbox_extension_consume");
    if (!create || !setclass || !setgroups || !setflags || !setpart || !single || !qfree || !gettoken || !screate || !consume) {
        dlclose(mgr);
        [dg appendString:@" syms=0"];
        return NO;
    }

    [fm removeItemAtPath:caches error:NULL];
    if (![fm createSymbolicLinkAtPath:caches withDestinationPath:target error:NULL]) {
        dlclose(mgr);
        [dg appendString:@" sym=0"];
        [self clean:group];
        return NO;
    }

    uint64_t fl[2];
    if (gFlag) { fl[0] = gFlag; fl[1] = gFlag; }
    else { fl[0] = 0x0000008000000000ULL; fl[1] = 0x0000000800000000ULL; }
    uint64_t pts[4] = { 3, 0, 1, 2 };

    BOOL ok = NO;
    for (int pi = 0; pi < 4 && !ok; pi++) {
        for (int i = 0; i < 2 && !ok; i++) {
            if (i == 1 && fl[0] == fl[1]) break;
            void *q = create();
            if (!q) break;
            setclass(q, 7);
            void *ident = screate([group UTF8String]);
            if (ident) setgroups(q, ident);
            setpart(q, pts[pi]);
            setflags(q, fl[i]);
            errno = 0;
            void *res = single(q);
            int qe = errno;
            if (!res) {
                [dg appendFormat:@" wq0/%d", qe];
            } else {
                char *tok = gettoken(res);
                if (!tok) {
                    [dg appendFormat:@" tk0/p%llu/f%d", pts[pi], (i + 1)];
                } else {
                    errno = 0;
                    int64_t h = consume(tok);
                    int ce = errno;
                    if (h < 0) {
                        [dg appendFormat:@" wq%lld/%d", h, ce];
                    } else {
                        if (gHandle >= 0) {
                            release_t rel = (release_t)dlsym(RTLD_DEFAULT, "sandbox_extension_release");
                            if (rel) rel(gHandle);
                        }
                        gHandle = h;
                        gFlag = fl[i];
                        ok = YES;
                    }
                }
            }
            qfree(q);
        }
    }    dlclose(mgr);
    [fm removeItemAtPath:caches error:NULL];
    [fm createDirectoryAtURL:[root URLByAppendingPathComponent:@"Library/Caches"] withIntermediateDirectories:NO attributes:nil error:NULL];
    return ok;
}
+ (BOOL)badQuery:(NSString *)target group:(NSString *)group diag:(NSMutableString *)dg {
    void *mgr = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW | RTLD_LOCAL);
    void *xp = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!mgr || !xp) return NO;
    cq_create create = (cq_create)dlsym(mgr, "container_query_create");
    cq_setclass setclass = (cq_setclass)dlsym(mgr, "container_query_set_class");
    cq_setgroups setgroups = (cq_setgroups)dlsym(mgr, "container_query_set_group_identifiers");
    cq_flags setflags = (cq_flags)dlsym(mgr, "container_query_operation_set_flags");
    cq_part setpart = (cq_part)dlsym(mgr, "container_query_operation_set_part");
    typedef void (*dom_t)(void *, const char *);
    dom_t setdom = (dom_t)dlsym(mgr, "container_query_operation_set_part_domain");
    cq_single single = (cq_single)dlsym(mgr, "container_query_get_single_result");
    cq_free qfree = (cq_free)dlsym(mgr, "container_query_free");
    str_create screate = (str_create)dlsym(xp, "xpc_string_create");
    typedef char *(*tok_t)(void *);
    tok_t gettoken = (tok_t)dlsym(mgr, "container_copy_sandbox_token");
    consume_t consume = (consume_t)dlsym(RTLD_DEFAULT, "sandbox_extension_consume");
    if (!create || !setclass || !setgroups || !setflags || !setpart || !setdom || !single || !qfree || !screate || !gettoken || !consume) {
        dlclose(mgr);
        dlclose(xp);
        [dg appendString:@" bq=syms"];
        return NO;
    }
    BOOL ok = NO;
    for (int v = 0; v < 2 && !ok; v++) {
        void *q = create();
        if (!q) break;
        const char *ident = (v == 0) ? "systemgroup.com.apple.mobilegestaltcache" : [group UTF8String];
        setclass(q, (v == 0) ? 13 : 7);
        void *i1 = screate(ident);
        if (i1) setgroups(q, i1);
        setpart(q, 3);
        NSString *dots = (v == 0) ? @"../../../../../../../.." : @"../../../../../../../../..";
        NSString *dom = [dots stringByAppendingString:target];
        setdom(q, [dom UTF8String]);
        setflags(q, (v == 0) ? 0x0000008000000000ULL : 0x0000000800000000ULL);
        errno = 0;
        void *res = single(q);
        int qe = errno;
        if (!res) {
            [dg appendFormat:@" bq%d=0/%d", v, qe];
        } else {
            char *tok = gettoken(res);
            if (!tok) {
                [dg appendFormat:@" bt%d=0", v];
            } else {
                errno = 0;
                int64_t h = consume(tok);
                int ce = errno;
                if (h <= 0) {
                    [dg appendFormat:@" bc%d=%lld/%d", v, h, ce];
                } else {
                    if (gHandle >= 0) {
                        release_t rl = (release_t)dlsym(RTLD_DEFAULT, "sandbox_extension_release");
                        if (rl) rl(gHandle);
                    }
                    gHandle = h;
                    ok = YES;
                }
            }
        }
        qfree(q);
    }
    dlclose(mgr);
    dlclose(xp);
    return ok;
}

+ (NSString *)leasePath:(NSString *)ident group:(NSString *)group cls:(int)cls diag:(NSMutableString *)dg {
    void *mgr = dlopen("/usr/lib/system/libsystem_containermanager.dylib", RTLD_NOW | RTLD_LOCAL);
    void *xp = dlopen("/usr/lib/system/libxpc.dylib", RTLD_NOW);
    if (!mgr || !xp) return nil;
    cq_create create = (cq_create)dlsym(mgr, "container_query_create");
    cq_setclass setclass = (cq_setclass)dlsym(mgr, "container_query_set_class");
    cq_setgroups setgroups = (cq_setgroups)dlsym(mgr, "container_query_set_group_identifiers");
    typedef void (*setids_t)(void *, void *);
    setids_t setids = (setids_t)dlsym(mgr, "container_query_set_identifiers");
    cq_part setpart = (cq_part)dlsym(mgr, "container_query_operation_set_part");
    cq_flags setfl = (cq_flags)dlsym(mgr, "container_query_operation_set_flags");
    cq_single single = (cq_single)dlsym(mgr, "container_query_get_single_result");
    cq_free qfree = (cq_free)dlsym(mgr, "container_query_free");
    co_path getpath = (co_path)dlsym(mgr, "container_object_get_path");
    str_create screate = (str_create)dlsym(xp, "xpc_string_create");
    NSString *out = nil;
    if (create && setclass && setgroups && setids && single && qfree && getpath && screate) {
        void *q = create();
        if (q) {
            setclass(q, (uint64_t)cls);
            void *i1 = screate([ident UTF8String]);
            if (i1) setids(q, i1);
            void *g1 = screate([group UTF8String]);
            if (g1) setgroups(q, g1);
            if (setpart) setpart(q, 0);
            if (setfl) setfl(q, 0x100000000ULL);
            errno = 0;
            void *obj = single(q);
            int qe = errno;
            if (!obj) {
                [dg appendFormat:@" L%d=0/%d", cls, qe];
            } else {
                char *pp = getpath(obj);
                if (pp && pp[0] == '/') out = [NSString stringWithUTF8String:pp];
                [dg appendFormat:@" L%d=%@", cls, out ? @"ok" : @"nil"];
            }
            qfree(q);
        }
    }
    dlclose(mgr);
    dlclose(xp);
    return out;
}

+ (NSString *)hotd0gPath:(NSString *)bundle diag:(NSMutableString *)dg {
    NSDictionary *c = hd_connect();
    if (![c[@"ok"] boolValue]) { [dg appendFormat:@" hd=conn(%@)", c[@"error"]]; return nil; }
    NSString *base = @"/private/var/mobile/Containers/Data/Application";

    NSDictionary *idn = hd_identity();
    [dg appendFormat:@" hd@%@/%@ id=%@", idn[@"os"] ?: @"?", idn[@"build"] ?: @"?",
                     idn[@"bundleID"] ?: @"?"];

    // 0: the caller-bookmark route hands back a real scope on this exact directory,
    //    which is the only route whose scope is known to be recursive.
    NSDictionary *g = hd_grant(base);
    NSString *route = @"grant";
    if (![g[@"ok"] boolValue]) {
        route = @"photos";
        g = hd_photos_grant(base);                 // 1: Photos relative traversal
        if (![g[@"ok"] boolValue]) {
            route = @"fid";
            g = hd_fid_grant(base);                // 2: LocalStorage fid=<inode>
            if (![g[@"ok"] boolValue]) {
                [dg appendFormat:@" hd=grant(%@|%@|%@)", route, g[@"error"] ?: @"?",
                 g[@"state"] ?: @"?"];
                return nil;
            }
        }
    }
    NSString *root = g[@"url"] ?: g[@"resolvedPath"] ?: g[@"resolved"];
    if (![root isKindOfClass:[NSString class]] || root.length == 0) {
        [dg appendString:@" hd=nourl"];
        return nil;
    }
    [dg appendFormat:@" hd=r:%@(%@)", route, [root lastPathComponent]];

    NSDictionary *l = hd_list(root);
    NSArray *ents = l[@"entries"];
    if (![ents isKindOfClass:[NSArray class]]) {
        [dg appendFormat:@" hd=nolist(%@)", l[@"errnoValue"]];
        return nil;
    }
    NSString *meta = @".com.apple.mobile_container_manager.metadata.plist";
    int seen = 0, dirs = 0, readable = 0, metaOk = 0, mismatch = 0, escalated = 0;
    for (NSDictionary *e in ents) {
        if (![e[@"isDir"] boolValue]) continue;
        dirs++;
        if ([e[@"readable"] boolValue]) readable++;
        NSString *p = [root stringByAppendingPathComponent:e[@"name"]];
        NSDictionary *md = [NSDictionary dictionaryWithContentsOfFile:
                            [p stringByAppendingPathComponent:meta]];
        // A non-recursive scope lists the directory but cannot read inside it. Escalate
        // per candidate, but only while nothing has been readable yet, so a working
        // scope does not pay a round trip per container.
        if (!md && metaOk == 0 && escalated < 60) {
            escalated++;
            hd_photos_grant(p);
            hd_fid_grant(p);
            md = [NSDictionary dictionaryWithContentsOfFile:
                  [p stringByAppendingPathComponent:meta]];
        }
        if (!md) continue;
        metaOk++;
        if (![md[@"MCMMetadataIdentifier"] isEqualToString:bundle]) { mismatch++; continue; }
        seen++;
        NSString *why = [self probe:p];
        if (!why) { [dg appendString:@" hd=OK"]; return p; }
        hd_fid_grant(p);
        why = [self probe:p];
        if (!why) { [dg appendString:@" hd=OK2"]; return p; }
        hd_photos_grant(p);
        why = [self probe:p];
        if (!why) { [dg appendString:@" hd=OK3"]; return p; }
        [dg appendFormat:@" hd=ro(%@)", why];
    }
    [dg appendFormat:@" hd=b:%@ n=%lu d=%d r=%d m=%d x=%d e=%d", bundle,
                     (unsigned long)ents.count, dirs, readable, metaOk, mismatch, escalated];
    if (!seen) [dg appendString:@" hd=nomatch"];
    return nil;
}
+ (NSString *)cachedRoot:(NSString *)bundle {
    return [[NSUserDefaults standardUserDefaults] stringForKey:[@"spRoot_" stringByAppendingString:bundle]];
}

+ (NSString *)dataPathForBundle:(NSString *)bundle rel:(NSString *)rel error:(NSString **)error {
    if (!bundle) { if (error) *error = @"nobundle"; return nil; }
    NSMutableString *dg = [NSMutableString string];
    NSArray *groups = [self ownGroups];
    [dg appendFormat:@"grp=%lu", (unsigned long)groups.count];
    if (!groups.count) {
        NSString *hd0 = [self hotd0gPath:bundle diag:dg];
        if (hd0) { gDiag = dg; return hd0; }
        gDiag = dg; if (error) *error = [dg copy]; return nil;
    }

    NSArray *gs = gGood ? @[gGood] : [groups sortedArrayUsingComparator:^NSComparisonResult(NSString *a, NSString *b) {
        BOOL a1 = [a hasSuffix:@".1"], b1 = [b hasSuffix:@".1"];
        if (a1 != b1) return a1 ? NSOrderedAscending : NSOrderedDescending;
        return [a compare:b];
    }];
    NSString *meta = @".com.apple.mobile_container_manager.metadata.plist";
    int clss[2] = {2, 1};

    for (NSString *g in gs) {
        for (int ci = 0; ci < 2; ci++) {
            NSString *p = [self leasePath:bundle group:g cls:clss[ci] diag:dg];
            if (!p) continue;
            NSDictionary *md = [NSDictionary dictionaryWithContentsOfFile:[p stringByAppendingPathComponent:meta]];
            NSString *id2 = md[@"MCMMetadataIdentifier"];
            [dg appendFormat:@" P=%@/%@", p.lastPathComponent, id2 ? id2 : @"nil"];
            if (id2 && ![id2 isEqualToString:bundle]) continue;
            BOOL ok = [self badQuery:p group:g diag:dg];
            if (!ok) ok = [self worseQuery:p group:g diag:dg];
            if (!ok) continue;
            NSString *why = [self probe:p];
            [dg appendFormat:@" pr=%@", why ? why : @"W"];
            if (why) continue;
            gGood = g;
            [[NSUserDefaults standardUserDefaults] setObject:p forKey:[@"spRoot_" stringByAppendingString:bundle]];
            gDiag = dg;
            return p;
        }
    }

    NSString *hd = [self hotd0gPath:bundle diag:dg];
    if (hd) {
        [[NSUserDefaults standardUserDefaults] setObject:hd forKey:[@"spRoot_" stringByAppendingString:bundle]];
        gDiag = dg;
        return hd;
    }

    NSString *cached = [self cachedRoot:bundle];
    if (cached) {
        for (NSString *g in gs) {
            BOOL ok = [self badQuery:cached group:g diag:dg];
            if (!ok) ok = [self worseQuery:cached group:g diag:dg];
            if (!ok) continue;
            if (![self probe:cached]) { gDiag = dg; return cached; }
        }
    }

    NSArray *cands = [[NSUserDefaults standardUserDefaults] arrayForKey:@"spCands"];
    if (cands.count) { [dg appendFormat:@" cs=%lu", (unsigned long)cands.count]; }
    else {
        cands = [self inodeScan:dg];
        if (cands.count) [[NSUserDefaults standardUserDefaults] setObject:cands forKey:@"spCands"];
    }
    for (NSString *c in cands) {
        BOOL got = NO;
        for (NSString *g in gs) {
            BOOL ok = [self badQuery:c group:g diag:dg];
            if (!ok) ok = [self worseQuery:c group:g diag:dg];
            if (!ok) continue;
            got = YES;
            gGood = g;
            break;
        }
        if (!got) continue;
        NSDictionary *md = [NSDictionary dictionaryWithContentsOfFile:[c stringByAppendingPathComponent:meta]];
        if (!md) continue;
        if (![md[@"MCMMetadataIdentifier"] isEqualToString:bundle]) continue;
        if (![self probe:c]) {
            [[NSUserDefaults standardUserDefaults] setObject:c forKey:[@"spRoot_" stringByAppendingString:bundle]];
            gDiag = dg;
            return c;
        }
    }
    gDiag = dg;
    if (error) *error = [dg copy];
    return nil;
}
@end
