// SPDX-License-Identifier: MIT
#import <AppKit/NSRunningApplication.h>
#import <Foundation/NSNumber.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <signal.h>
#import <unistd.h>

static char PearsRunningApplicationPIDKey;
static char PearsRunningApplicationBundleURLKey;
static char PearsRunningApplicationBundleIdentifierKey;

typedef CFTypeRef (*PearsLSCopyASNForPIDFn)(int);
typedef CFTypeRef (*PearsLSCopyApplicationInformationItemFn)(int, CFTypeRef,
    CFStringRef);
typedef int (*PearsKillFn)(pid_t, int);
typedef CFTypeRef (*PearsLSCopyApplicationInformationItemFn)(int, CFTypeRef,
    CFStringRef);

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

@end
