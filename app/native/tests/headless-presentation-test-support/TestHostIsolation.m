// ───────────────────────────────────────────────────────────────
// MODULE: Test Host Isolation
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Keeps a test host and its children away from the person's library, settings, clipboard and speakers.
// It installs at load, before any test runs, so no test has to opt in or can forget it:
//   1. every temporary file lies in one folder of this host, which is removed when it ends. What a
//      crashed host left is removed by the next one,
//   2. the home folder of the host and its children is a temporary one, so every path built from
//      it, model stores of linked packages included, starts empty,
//   3. the kernel ends any process of the host that still opens a sealed path of the real home. A
//      host that cannot be sealed ends before its first test,
//   4. preference domains live in a temporary folder that goes away with the host. That holds for
//      the standard one too, which every test host on this Mac would otherwise share,
//   5. the kernel keeps the host from the system sound service, so no alert beep is heard. AppKit
//      beeps by itself for a key press nobody handles, which tests cause without knowing it,
//   6. a sound or player that gets past the app's silent output ends the host,
//   7. the general clipboard is one of this host's own, for the app code and for AppKit's copy and paste.
#import "HeadlessPresentation.h"

#import <AppKit/AppKit.h>
#import <AVFoundation/AVFoundation.h>
#import <objc/runtime.h>
#import <pwd.h>
#import <servers/bootstrap.h>

// Deprecated since 10.8 and still what the system's own tools use. The header leaves out the
// form that takes a written profile.
extern int sandbox_init(const char *profile, uint64_t flags, char **error);
// Asks the kernel whether it refuses an operation. No header declares it or its filter values.
extern int sandbox_check(pid_t process, const char *operation, int filter, ...);
enum { SandboxFilterPath = 1, SandboxFilterPreferenceDomain = 6, SandboxCheckNoReport = 0x40000000 };

static const char *const systemSoundService = "com.apple.audio.SystemSoundServer-OSX";

NSString *const TranscriberTestHostDecoyDomain = @"com.skilled.transcriber.test-host-decoy";

NSString *const TranscriberTestHostModelsHint = @"A test host starts with an empty home, so an installed model is not found. "
    "Name a home with cloned models in CFFIXED_USER_HOME, as the README of headless-presentation-test-support shows.";

static NSString *temporaryRoot;
static NSArray<NSString *> *sealedPaths;
static _Thread_local NSInteger countedSounds = -1;

static NSString *TranscriberRealPath(NSString *path) {
    char resolved[PATH_MAX];
    return realpath(path.fileSystemRepresentation, resolved) ? @(resolved) : path;
}

/// The earlier name stays encoded, as in the app's own legacy table.
static NSString *TranscriberDecoded(NSString *base64) {
    return [[NSString alloc] initWithData:[[NSData alloc] initWithBase64EncodedString:base64 options:0] encoding:NSUTF8StringEncoding];
}

/// The account's own home, because HOME and CFFIXED_USER_HOME may point elsewhere.
static NSString *TranscriberAccountHome(void) {
    return TranscriberRealPath(@(getpwuid(getuid())->pw_dir));
}

static void TranscriberReplaceMethod(Method method, id (^make)(IMP original)) {
    method_setImplementation(method, imp_implementationWithBlock(make(method_getImplementation(method))));
}

/// FileManager and URL both answer with this property. TMPDIR would not do, because Foundation asks
/// macOS for the folder of the account and does not read it. NSTemporaryDirectory() cannot be
/// replaced here. The guard suite shadows its name in the test target and keeps it out of the sources.
static void TranscriberMoveTemporaryFolder(void) {
    // Not the resolved path: tests compare paths, and Foundation leaves /private out of its own.
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:[temporaryRoot.lastPathComponent stringByAppendingPathComponent:@"Files"]];
    [NSFileManager.defaultManager createDirectoryAtPath:path withIntermediateDirectories:YES attributes:nil error:nil];
    NSURL *folder = [NSURL fileURLWithPath:path isDirectory:YES];
    TranscriberReplaceMethod(class_getInstanceMethod(NSFileManager.class, @selector(temporaryDirectory)), ^id(IMP original) {
        return ^NSURL *(NSFileManager *manager) { return folder; };
    });
}

/// Foundation builds every home path from CFFIXED_USER_HOME, also in linked packages and children.
/// A run that brings its own folder, such as a render or a check with cloned models, keeps it.
static void TranscriberMoveHome(void) {
    const char *given = getenv("CFFIXED_USER_HOME");
    if (given && *given && ![TranscriberRealPath(@(given)) isEqualToString:TranscriberAccountHome()]) return;
    NSString *home = [temporaryRoot stringByAppendingPathComponent:@"Home"];
    for (NSString *folder in @[@"Library/Application Support", @"Library/Caches", @"Library/Preferences", @"Documents", @"Desktop", @"Downloads"]) {
        [NSFileManager.defaultManager createDirectoryAtPath:[home stringByAppendingPathComponent:folder]
                                withIntermediateDirectories:YES attributes:nil error:nil];
    }
    // macOS compiles its text recognition models into the caches of the running program, which took
    // over three minutes with an empty folder. The test runner keeps that one cache between runs.
    NSString *compiled = [NSString stringWithFormat:@"Library/Caches/%@/com.apple.e5rt.e5bundlecache", NSProcessInfo.processInfo.processName];
    NSString *kept = [TranscriberAccountHome() stringByAppendingPathComponent:compiled];
    NSString *link = [home stringByAppendingPathComponent:compiled];
    [NSFileManager.defaultManager createDirectoryAtPath:kept withIntermediateDirectories:YES attributes:nil error:nil];
    [NSFileManager.defaultManager createDirectoryAtPath:link.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:nil];
    [NSFileManager.defaultManager createSymbolicLinkAtPath:link withDestinationPath:kept error:nil];
    setenv("CFFIXED_USER_HOME", home.fileSystemRepresentation, 1);
}

/// What the kernel still lets through, or nil. An exit test runs in a child that inherits the seal
/// and may not set its own, so this asks for the effect and not for the result of the call.
static NSString *TranscriberSealGap(NSArray<NSString *> *domains) {
    for (NSString *path in sealedPaths) {
        for (NSString *operation in @[@"file-read-metadata", @"file-read-data", @"file-write-data"]) {
            if (!sandbox_check(getpid(), operation.UTF8String, SandboxFilterPath | SandboxCheckNoReport, path.fileSystemRepresentation)) return path;
        }
    }
    for (NSString *domain in domains) {
        if (!sandbox_check(getpid(), "user-preference-read", SandboxFilterPreferenceDomain | SandboxCheckNoReport, domain.UTF8String)) return domain;
    }
    mach_port_t sounds = MACH_PORT_NULL;
    return bootstrap_look_up(bootstrap_port, systemSoundService, &sounds) == KERN_SUCCESS ? @"the system sound service" : nil;
}

static void TranscriberSealRealPaths(void) {
    NSString *home = TranscriberAccountHome();
    NSString *earlier = TranscriberDecoded(@"TXVlc2xp");
    NSString *decoy = [temporaryRoot.stringByDeletingLastPathComponent stringByAppendingPathComponent:@"transcriber-test-host-decoy"];
    [NSFileManager.defaultManager createDirectoryAtPath:decoy withIntermediateDirectories:YES attributes:nil error:nil];
    NSArray<NSString *> *domains = @[@"com.skilled.transcriber", TranscriberDecoded(@"Y29tLm11ZXNsaS5hcHA="), TranscriberTestHostDecoyDomain];
    NSMutableArray<NSString *> *paths = [NSMutableArray array];
    for (NSString *path in @[
        @"Library/Application Support/Skilled Transcriber",
        @"Library/Application Support/Skilled Transcriber Backups",
        @"Library/Application Support/Skilled Transcriber Migration",
        [@"Library/Application Support/" stringByAppendingString:earlier],
        @"Library/Application Support/FluidAudio",
        @"Library/Keychains/login.keychain-db",
        @".cache/transcriber", [@".cache/" stringByAppendingString:earlier.lowercaseString],
        @".config/transcriber", [@".config/" stringByAppendingString:earlier.lowercaseString],
        @"Documents/huggingface",
    ]) [paths addObject:[home stringByAppendingPathComponent:path]];
    for (NSString *domain in domains) [paths addObject:[home stringByAppendingFormat:@"/Library/Preferences/%@.plist", domain]];
    [paths addObject:decoy];
    sealedPaths = paths;

    NSMutableString *real = [NSMutableString string];
    for (NSString *path in sealedPaths) [real appendFormat:@" (subpath \"%@\")", path];
    // A question about a real file finds nothing and does not end the host, because the kernel asks it
    // too when a test looks at which files other programs have open. The later rule wins.
    NSMutableString *profile = [NSMutableString stringWithFormat:
        @"(version 1)(allow default)(deny file-read*%@)(deny (with send-signal SIGKILL) file-read-data file-write*%@", real, real];
    // The preferences daemon opens the files itself, so the seal on them would not hold. Without the
    // daemon a child opens the file and is ended. The host may already be connected, and is refused.
    [profile appendString:@")(deny user-preference-read user-preference-write"];
    for (NSString *domain in domains) [profile appendFormat:@" (preference-domain \"%@\")", domain];
    [profile appendFormat:@")(deny mach-lookup (global-name \"com.apple.cfprefsd.daemon\") (global-name \"com.apple.cfprefsd.agent\") (global-name \"%s\"))", systemSoundService];
    char *error = NULL;
    sandbox_init(profile.UTF8String, 0, &error);
    NSString *gap = TranscriberSealGap(domains);
    if (gap) {
        fprintf(stderr, "[test host] Stopped before the first test: this process can still reach %s (%s). Run it outside any other sandbox.\n",
                gap.UTF8String, error ?: "no reason given");
        _exit(EXIT_FAILURE);
    }
    // A killed process cannot explain itself, so the reason stands in the log beforehand.
    fprintf(stderr, "[test host] Sealed: signal 9 in this run means a test opened the person's own library, models, preferences or Keychain.\n");
}

/// A preference domain named by an absolute path is stored at that path.
static NSString *TranscriberIsolatedDomain(NSString *name) {
    if (name.length == 0 || name.isAbsolutePath || [name isEqualToString:NSGlobalDomain]) return name;
    return [[temporaryRoot stringByAppendingPathComponent:@"Preferences"] stringByAppendingPathComponent:name];
}

static void TranscriberIsolatePreferences(void) {
    [NSFileManager.defaultManager createDirectoryAtPath:[temporaryRoot stringByAppendingPathComponent:@"Preferences"]
                            withIntermediateDirectories:YES attributes:nil error:nil];
    TranscriberReplaceMethod(class_getInstanceMethod(NSUserDefaults.class, @selector(initWithSuiteName:)), ^id(IMP original) {
        // An init method takes its receiver over and returns it owned. ARC cannot see that through a
        // block, so both travel as plain pointers.
        return ^void *(void *defaults, NSString *name) {
            return ((void *(*)(void *, SEL, NSString *))original)(defaults, @selector(initWithSuiteName:), TranscriberIsolatedDomain(name));
        };
    });
    TranscriberReplaceMethod(class_getInstanceMethod(NSUserDefaults.class, @selector(persistentDomainForName:)), ^id(IMP original) {
        return ^NSDictionary *(NSUserDefaults *defaults, NSString *name) {
            return ((NSDictionary *(*)(id, SEL, id))original)(defaults, @selector(persistentDomainForName:), TranscriberIsolatedDomain(name));
        };
    });
    TranscriberReplaceMethod(class_getInstanceMethod(NSUserDefaults.class, @selector(setPersistentDomain:forName:)), ^id(IMP original) {
        return ^(NSUserDefaults *defaults, NSDictionary *domain, NSString *name) {
            ((void (*)(id, SEL, id, id))original)(defaults, @selector(setPersistentDomain:forName:), domain, TranscriberIsolatedDomain(name));
        };
    });
    TranscriberReplaceMethod(class_getInstanceMethod(NSUserDefaults.class, @selector(removePersistentDomainForName:)), ^id(IMP original) {
        return ^(NSUserDefaults *defaults, NSString *name) {
            ((void (*)(id, SEL, id))original)(defaults, @selector(removePersistentDomainForName:), TranscriberIsolatedDomain(name));
        };
    });
}

/// Runs after the named domains moved, so the replacement for the standard one is stored with them.
static void TranscriberIsolateStandardPreferences(void) {
    NSUserDefaults *shared = NSUserDefaults.standardUserDefaults;
    NSUserDefaults *isolated = [[NSUserDefaults alloc] initWithSuiteName:@"standard"];
    TranscriberReplaceMethod(class_getClassMethod(NSUserDefaults.class, @selector(standardUserDefaults)), ^id(IMP original) {
        return ^NSUserDefaults *(Class defaults) { return isolated; };
    });
    // Foundation reads the language and region of the process from the shared object, and tests pin
    // them with a volatile domain, which is never written.
    TranscriberReplaceMethod(class_getInstanceMethod(NSUserDefaults.class, @selector(setVolatileDomain:forName:)), ^id(IMP original) {
        return ^(NSUserDefaults *defaults, NSDictionary *domain, NSString *name) {
            ((void (*)(id, SEL, id, id))original)(defaults, @selector(setVolatileDomain:forName:), domain, name);
            if (defaults == isolated) ((void (*)(id, SEL, id, id))original)(shared, @selector(setVolatileDomain:forName:), domain, name);
        };
    });
}

static NSPasteboard *clipboard;

static void TranscriberReleaseClipboard(void) { [clipboard releaseGlobally]; }

/// The clipboard server outlives the host, so the stand-in is made at its first use and handed back at the end.
static void TranscriberIsolateClipboard(void) {
    TranscriberReplaceMethod(class_getClassMethod(NSPasteboard.class, @selector(generalPasteboard)), ^id(IMP original) {
        return ^NSPasteboard *(Class pasteboard) {
            static dispatch_once_t once;
            dispatch_once(&once, ^{
                clipboard = [NSPasteboard pasteboardWithUniqueName];
                atexit(TranscriberReleaseClipboard);
            });
            return clipboard;
        };
    });
}

static void TranscriberSoundEscaped(void) {
    if (countedSounds >= 0) {
        countedSounds += 1;
        return;
    }
    fprintf(stderr, "[test host] A test played a sound. Play it through SoundOutput, which is silent here.\n%s\n",
            NSThread.callStackSymbols.description.UTF8String);
    abort();
}

static void TranscriberSilenceSounds(void) {
    TranscriberReplaceMethod(class_getInstanceMethod(NSSound.class, @selector(play)), ^id(IMP original) {
        return ^BOOL(NSSound *sound) {
            TranscriberSoundEscaped();
            return YES;
        };
    });
    // SoundOutput starts a player at volume 0, because tests check the position of a running one.
    // A player with any volume went around it.
    TranscriberReplaceMethod(class_getInstanceMethod(AVAudioPlayer.class, @selector(play)), ^id(IMP original) {
        return ^BOOL(AVAudioPlayer *player) {
            if (player.volume > 0) { TranscriberSoundEscaped(); return YES; }
            return ((BOOL (*)(id, SEL))original)(player, @selector(play));
        };
    });
    TranscriberReplaceMethod(class_getInstanceMethod(AVAudioPlayer.class, @selector(playAtTime:)), ^id(IMP original) {
        return ^BOOL(AVAudioPlayer *player, NSTimeInterval time) {
            if (player.volume > 0) { TranscriberSoundEscaped(); return YES; }
            return ((BOOL (*)(id, SEL, NSTimeInterval))original)(player, @selector(playAtTime:), time);
        };
    });
    TranscriberReplaceMethod(class_getInstanceMethod(AVPlayer.class, @selector(play)), ^id(IMP original) {
        return ^(AVPlayer *player) {
            if (!player.muted && player.volume > 0) return TranscriberSoundEscaped();
            ((void (*)(id, SEL))original)(player, @selector(play));
        };
    });
    for (NSString *name in @[@"setRate:", @"playImmediatelyAtRate:"]) {
        SEL selector = NSSelectorFromString(name);
        TranscriberReplaceMethod(class_getInstanceMethod(AVPlayer.class, selector), ^id(IMP original) {
            return ^(AVPlayer *player, float rate) {
                if (rate != 0 && !player.muted && player.volume > 0) return TranscriberSoundEscaped();
                ((void (*)(id, SEL, float))original)(player, selector, rate);
            };
        });
    }
}

static void TranscriberRemoveTemporaryRoot(void) {
    [NSFileManager.defaultManager removeItemAtPath:temporaryRoot error:nil];
    // The command line tools this host started made a support folder of their own.
    TranscriberTestHostRemoveDeadFolders(NSTemporaryDirectory());
}

__attribute__((constructor)) static void TranscriberInstallTestHostIsolation(void) {
    @autoreleasepool {
        temporaryRoot = [TranscriberRealPath(NSTemporaryDirectory())
            stringByAppendingPathComponent:[NSString stringWithFormat:@"transcriber-test-host-%d", getpid()]];
        // An earlier process with the same number is gone, so its folder is nobody's.
        [NSFileManager.defaultManager removeItemAtPath:temporaryRoot error:nil];
        TranscriberTestHostRemoveDeadFolders(NSTemporaryDirectory());
        TranscriberMoveTemporaryFolder();
        TranscriberMoveHome();
        TranscriberSealRealPaths();
        TranscriberIsolatePreferences();
        TranscriberIsolateStandardPreferences();
        TranscriberIsolateClipboard();
        TranscriberSilenceSounds();
        atexit(TranscriberRemoveTemporaryRoot);
    }
}

NSArray<NSString *> *TranscriberTestHostSealedPaths(void) { return sealedPaths; }

void TranscriberTestHostRemoveDeadFolders(NSString *folder) {
    NSFileManager *files = NSFileManager.defaultManager;
    for (NSString *name in [files contentsOfDirectoryAtPath:folder error:nil]) {
        // The second name is the support folder of a program outside the packaged app.
        for (NSString *prefix in @[@"transcriber-test-host-", @"transcriber-unpackaged-"]) {
            if (![name hasPrefix:prefix]) continue;
            NSString *number = [name substringFromIndex:prefix.length];
            pid_t owner = number.intValue;
            if (owner <= 0 || ![number isEqualToString:@(owner).stringValue]) continue;
            if (kill(owner, 0) == -1 && errno == ESRCH) [files removeItemAtPath:[folder stringByAppendingPathComponent:name] error:nil];
        }
    }
}

NSURL *TranscriberTestHostKeptFolder(void) {
    NSString *path = [NSTemporaryDirectory() stringByAppendingPathComponent:@"transcriber-test-kept"];
    [NSFileManager.defaultManager createDirectoryAtPath:path withIntermediateDirectories:YES attributes:nil error:nil];
    return [NSURL fileURLWithPath:path isDirectory:YES];
}

NSInteger TranscriberTestHostSoundsPlayed(NS_NOESCAPE void (^block)(void)) {
    countedSounds = 0;
    block();
    NSInteger played = countedSounds;
    countedSounds = -1;
    return played;
}
