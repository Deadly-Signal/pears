// SPDX-License-Identifier: MIT
#import <AppKit/NSRunningApplication.h>
#import <AppKit/NSWorkspace.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>
#import <AppKit/NSImage.h>
#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CGImage.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <signal.h>
#import <unistd.h>

static char PearsRunningApplicationPIDKey;
static char PearsRunningApplicationBundleURLKey;
static char PearsRunningApplicationBundleIdentifierKey;
static char PearsRunningApplicationExecutableURLKey;

typedef CFTypeRef (*PearsLSCopyASNForPIDFn)(int);
typedef CFTypeRef (*PearsLSCopyApplicationInformationItemFn)(int, CFTypeRef,
    CFStringRef);
typedef int (*PearsKillFn)(pid_t, int);

static int PearsRunningApplicationSignal(pid_t pid, int signalNumber)
{
    // Resolve the libc entry point dynamically so the clean-room build does
    // not hard-link a $UNIX2003-suffixed alias that pearOS need not export.
    PearsKillFn killFunction = (PearsKillFn)dlsym(RTLD_DEFAULT, "kill");
    if (killFunction == NULL)
        killFunction = (PearsKillFn)dlsym(RTLD_DEFAULT, "kill$UNIX2003");
    return killFunction != NULL ? killFunction(pid, signalNumber) : -1;
}

static id PearsRunningApplicationValue(NSRunningApplication *application,
    CFStringRef key)
{
    PearsLSCopyASNForPIDFn copyASN = (PearsLSCopyASNForPIDFn)dlsym(
        RTLD_DEFAULT, "_LSCopyApplicationASNForPID");
    PearsLSCopyApplicationInformationItemFn copyItem =
        (PearsLSCopyApplicationInformationItemFn)dlsym(RTLD_DEFAULT,
            "_LSCopyApplicationInformationItem");
    if (copyASN == NULL || copyItem == NULL || key == NULL)
        return nil;
    CFTypeRef asn = copyASN(application.processIdentifier);
    if (asn == NULL)
        return nil;
    CFTypeRef value = copyItem(0, asn, key);
    CFRelease(asn);
    return value != NULL ? CFBridgingRelease(value) : nil;
}

@implementation NSRunningApplication

+ (instancetype)runningApplicationWithProcessIdentifier:(int)processIdentifier
{
    if (processIdentifier <= 0 ||
        PearsRunningApplicationSignal((pid_t)processIdentifier, 0) != 0)
        return nil;
    NSRunningApplication *application = [[self alloc] init];
    objc_setAssociatedObject(application, &PearsRunningApplicationPIDKey,
        @(processIdentifier), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return application;
}

+ (instancetype)runningApplicationWithBundleIdentifier:(NSString *)identifier
{
    if (![identifier isKindOfClass:[NSString class]] || identifier.length == 0)
        return nil;
    return [[self runningApplicationsWithBundleIdentifier:identifier] firstObject];
}

+ (NSArray<NSRunningApplication *> *)runningApplicationsWithBundleIdentifier:
    (NSString *)identifier
{
    if (![identifier isKindOfClass:[NSString class]] || identifier.length == 0)
        return @[];
    NSMutableArray *matches = [NSMutableArray array];
    for (NSRunningApplication *application in
            [NSWorkspace sharedWorkspace].runningApplications) {
        if ([application.bundleIdentifier isEqualToString:identifier])
            [matches addObject:application];
    }
    return [matches copy];
}

+ (instancetype)runningApplicationWithURL:(NSURL *)url
{
    if (![url isKindOfClass:[NSURL class]])
        return nil;
    NSURL *target = [url absoluteURL];
    for (NSRunningApplication *application in
            [NSWorkspace sharedWorkspace].runningApplications)
        if ([application.bundleURL isEqual:target])
            return application;
    return nil;
}

- (int)processIdentifier
{
    return [objc_getAssociatedObject(self, &PearsRunningApplicationPIDKey)
        intValue];
}

- (NSString *)bundleIdentifier
{
    NSString *cached = objc_getAssociatedObject(self,
        &PearsRunningApplicationBundleIdentifierKey);
    if (cached != nil)
        return cached;
    CFStringRef *keyAddress = (CFStringRef *)dlsym(RTLD_DEFAULT,
        "_kLSBundleIdentifierKey");
    CFStringRef key = keyAddress != NULL ? *keyAddress : NULL;
    id value = PearsRunningApplicationValue(self, key);
    if ([value isKindOfClass:[NSString class]]) {
        objc_setAssociatedObject(self, &PearsRunningApplicationBundleIdentifierKey,
            value, OBJC_ASSOCIATION_COPY_NONATOMIC);
        return value;
    }
    return nil;
}

- (NSURL *)bundleURL
{
    NSURL *cached = objc_getAssociatedObject(self,
        &PearsRunningApplicationBundleURLKey);
    if (cached != nil)
        return cached;
    CFStringRef *keyAddress = (CFStringRef *)dlsym(RTLD_DEFAULT,
        "_kLSBundleURLKey");
    CFStringRef key = keyAddress != NULL ? *keyAddress : NULL;
    id value = PearsRunningApplicationValue(self, key);
    if ([value isKindOfClass:[NSURL class]]) {
        objc_setAssociatedObject(self, &PearsRunningApplicationBundleURLKey,
            value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return value;
    }
    return nil;
}

- (NSURL *)executableURL
{
    NSURL *cached = objc_getAssociatedObject(self,
        &PearsRunningApplicationExecutableURLKey);
    if (cached != nil)
        return cached;
    CFStringRef *keyAddress = (CFStringRef *)dlsym(RTLD_DEFAULT,
        "_kLSExecutableURLKey");
    id value = PearsRunningApplicationValue(self,
        keyAddress != NULL ? *keyAddress : NULL);
    if ([value isKindOfClass:[NSURL class]]) {
        objc_setAssociatedObject(self, &PearsRunningApplicationExecutableURLKey,
            value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return value;
    }
    return nil;
}

- (NSImage *)icon
{
    NSURL *url = self.bundleURL;
    if (url == nil)
        return nil;
    typedef CGImageRef (*PearsLSCopyIconForURLFn)(CFURLRef, int);
    PearsLSCopyIconForURLFn copyIcon = (PearsLSCopyIconForURLFn)dlsym(
        RTLD_DEFAULT, "_LSCopyIconForURL");
    CGImageRef image = copyIcon != NULL ?
        copyIcon((__bridge CFURLRef)url, 0) : NULL;
    if (image == NULL)
        return nil;
    NSImage *result = [[NSImage alloc] initWithCGImage:image
        size:NSMakeSize((CGFloat)CGImageGetWidth(image),
            (CGFloat)CGImageGetHeight(image))];
    CGImageRelease(image);
    return result;
}

- (BOOL)ownsMenuBar
{
    typedef CFTypeRef (*PearsLSCopyMenuBarOwnerFn)(int);
    PearsLSCopyMenuBarOwnerFn copyOwner = (PearsLSCopyMenuBarOwnerFn)dlsym(
        RTLD_DEFAULT, "_LSCopyMenuBarOwnerApplication");
    CFTypeRef owner = copyOwner != NULL ? copyOwner(0) : NULL;
    if (owner == NULL)
        return NO;
    CFStringRef *pidKey = (CFStringRef *)dlsym(RTLD_DEFAULT, "_kLSPIDKey");
    PearsLSCopyApplicationInformationItemFn copyItem =
        (PearsLSCopyApplicationInformationItemFn)dlsym(RTLD_DEFAULT,
            "_LSCopyApplicationInformationItem");
    CFTypeRef value = copyItem != NULL && pidKey != NULL && *pidKey != NULL ?
        copyItem(0, owner, *pidKey) : NULL;
    CFRelease(owner);
    BOOL owns = value != NULL &&
        [(__bridge id)value intValue] == self.processIdentifier;
    if (value != NULL)
        CFRelease(value);
    return owns;
}

- (BOOL)_launchServicesBooleanForKeyName:(const char *)name fallback:(BOOL)fallback
{
    PearsLSCopyASNForPIDFn copyASN = (PearsLSCopyASNForPIDFn)dlsym(
        RTLD_DEFAULT, "_LSCopyApplicationASNForPID");
    PearsLSCopyApplicationInformationItemFn copyItem =
        (PearsLSCopyApplicationInformationItemFn)dlsym(RTLD_DEFAULT,
            "_LSCopyApplicationInformationItem");
    CFStringRef *keyAddress = (CFStringRef *)dlsym(RTLD_DEFAULT, name);
    if (copyASN == NULL || copyItem == NULL || keyAddress == NULL ||
        *keyAddress == NULL)
        return fallback;
    CFTypeRef asn = copyASN(self.processIdentifier);
    if (asn == NULL)
        return fallback;
    CFTypeRef value = copyItem(0, asn, *keyAddress);
    CFRelease(asn);
    if (value == NULL)
        return fallback;
    BOOL result = CFGetTypeID(value) == CFBooleanGetTypeID() ?
        CFBooleanGetValue((CFBooleanRef)value) : fallback;
    CFRelease(value);
    return result;
}

- (BOOL)isActive
{
    return [self _launchServicesBooleanForKeyName:"_kLSApplicationIsActiveKey"
        fallback:NO];
}

- (BOOL)isHidden
{
    // TODO: Confirm this LaunchServices key against the runtime export table;
    // the safe fallback is false when the key is unavailable.
    return [self _launchServicesBooleanForKeyName:"_kLSApplicationIsHiddenKey"
        fallback:NO];
}

- (BOOL)isFinishedLaunching
{
    return [self _launchServicesBooleanForKeyName:
        "_kLSApplicationIsFinishedLaunchingKey" fallback:YES];
}
- (BOOL)isTerminated
{
    return PearsRunningApplicationSignal(
        (pid_t)self.processIdentifier, 0) != 0;
}

- (BOOL)activateWithOptions:(unsigned long long)options
{
    typedef Boolean (*PearsLSActivateFn)(CFTypeRef, unsigned int);
    PearsLSActivateFn activate = (PearsLSActivateFn)dlsym(RTLD_DEFAULT,
        "_LSSetApplicationActivationState");
    (void)options;
    if (activate == NULL)
        return NO;
    CFTypeRef asn = ((PearsLSCopyASNForPIDFn)dlsym(RTLD_DEFAULT,
        "_LSCopyApplicationASNForPID")) != NULL ?
        ((PearsLSCopyASNForPIDFn)dlsym(RTLD_DEFAULT,
            "_LSCopyApplicationASNForPID"))(self.processIdentifier) : NULL;
    if (asn == NULL)
        return NO;
    Boolean result = activate(asn, 1);
    CFRelease(asn);
    return result != false;
}

- (BOOL)terminate
{
    return PearsRunningApplicationSignal(
        (pid_t)self.processIdentifier, SIGTERM) == 0;
}

- (BOOL)forceTerminate
{
    return PearsRunningApplicationSignal(
        (pid_t)self.processIdentifier, SIGKILL) == 0;
}

- (BOOL)hide
{
    typedef Boolean (*PearsLSSetHiddenFn)(CFTypeRef, Boolean);
    PearsLSSetHiddenFn setHidden = (PearsLSSetHiddenFn)dlsym(RTLD_DEFAULT,
        "_LSSetApplicationHidden");
    PearsLSCopyASNForPIDFn copyASN = (PearsLSCopyASNForPIDFn)dlsym(
        RTLD_DEFAULT, "_LSCopyApplicationASNForPID");
    if (setHidden == NULL || copyASN == NULL)
        return NO;
    CFTypeRef asn = copyASN(self.processIdentifier);
    if (asn == NULL)
        return NO;
    Boolean result = setHidden(asn, true);
    CFRelease(asn);
    return result != false;
}

- (BOOL)unhide
{
    typedef Boolean (*PearsLSSetHiddenFn)(CFTypeRef, Boolean);
    PearsLSSetHiddenFn setHidden = (PearsLSSetHiddenFn)dlsym(RTLD_DEFAULT,
        "_LSSetApplicationHidden");
    PearsLSCopyASNForPIDFn copyASN = (PearsLSCopyASNForPIDFn)dlsym(
        RTLD_DEFAULT, "_LSCopyApplicationASNForPID");
    if (setHidden == NULL || copyASN == NULL)
        return NO;
    CFTypeRef asn = copyASN(self.processIdentifier);
    if (asn == NULL)
        return NO;
    Boolean result = setHidden(asn, false);
    CFRelease(asn);
    return result != false;
}

@end
