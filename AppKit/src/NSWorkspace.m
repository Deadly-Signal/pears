// SPDX-License-Identifier: MIT
#import <AppKit/NSWorkspace.h>
#import <AppKit/NSRunningApplication.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSFileManager.h>
#import <CoreServices/LaunchServices.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <string.h>
#import <errno.h>
#import <stdio.h>
#import <unistd.h>
#import <CoreGraphics/CGImage.h>

typedef CFArrayRef (*PearsCopyApplicationURLsForContentTypeFn)(
    CFStringRef contentType, LSRolesMask roles, CFErrorRef *error);
typedef LSRolesMask (*PearsGetOpenRolesFn)(void);
typedef void (^PearsLSOpenURLCompletionBlock)(CFTypeRef application,
    CFErrorRef error);
typedef void (*PearsLSOpenURLWithCompletionHandlerFn)(CFURLRef url,
    CFDictionaryRef options, PearsLSOpenURLCompletionBlock handler);
typedef NSURL *(*PearsGetURLToFinderReplacementFn)(void);
typedef void (*PearsFNNotifyByPathFn)(CFStringRef path, Boolean flag,
    CFStringRef notificationName);
typedef CFTypeRef (*PearsLSBindingCreateWithURLFn)(CFAllocatorRef allocator,
    CFURLRef url);

static NSWorkspace *NSSharedWorkspace;
static char NSWorkspaceRunningApplicationsKey;
static char NSWorkspacePreviousApplicationsKey;
static char NSWorkspaceLifecycleObserverKey;
typedef CFArrayRef (*PearsLSCopyMatchingApplicationsFn)(int session,
    CFDictionaryRef options);
typedef CFTypeRef (*PearsLSCopyFrontApplicationFn)(int session);
typedef CFTypeRef (*PearsLSCopyApplicationInformationItemFn)(int session,
    CFTypeRef asn, CFStringRef key);
typedef CFStringRef *PearsLSApplicationPIDKeyAddress;
typedef void (*PearsNSPerformServiceFn)(CFStringRef service, CFTypeRef pasteboard);
typedef Boolean (*PearsWorkspaceRevealURLsFn)(CFArrayRef urls,
    CFURLRef rootURL);
typedef CGImageRef (*PearsLSCopyIconForURLFn)(CFURLRef url, int iconType);

static PearsWorkspaceRevealURLsFn NSWorkspaceRevealURLsTransport(void)
{
    PearsWorkspaceRevealURLsFn reveal =
        (PearsWorkspaceRevealURLsFn)dlsym(RTLD_DEFAULT,
            "_NSWorkspaceRevealURLsInFileViewer");
    if (reveal == NULL)
        reveal = (PearsWorkspaceRevealURLsFn)dlsym(RTLD_DEFAULT,
            "_PearWorkspaceRevealURLsInFileViewer");
    return reveal;
}

static NSString *NSWorkspaceAppleScriptString(NSString *value)
{
    NSString *escaped = [value stringByReplacingOccurrencesOfString:@"\\"
        withString:@"\\\\"];
    escaped = [escaped stringByReplacingOccurrencesOfString:@"\""
        withString:@"\\\""];
    escaped = [escaped stringByReplacingOccurrencesOfString:@"\n"
        withString:@"\\n"];
    return [NSString stringWithFormat:@"\"%@\"", escaped];
}

static BOOL NSWorkspaceRunFinderScript(NSString *source)
{
    Class scriptClass = NSClassFromString(@"NSAppleScript");
    SEL initWithSource = sel_registerName("initWithSource:");
    SEL execute = sel_registerName("executeAndReturnError:");
    if (scriptClass == Nil ||
        ![scriptClass instancesRespondToSelector:initWithSource])
        return NO;
    id script = ((id (*)(id, SEL, id))objc_msgSend)(
        [scriptClass alloc], initWithSource, source);
    if (script == nil || ![script respondsToSelector:execute])
        return NO;
    NSDictionary *error = nil;
    id result = ((id (*)(id, SEL, id *))objc_msgSend)(script, execute, &error);
    return result != nil && error == nil;
}

static BOOL NSWorkspaceRevealURLsWithAppleEvents(NSArray<NSURL *> *urls,
    NSURL *rootURL)
{
    NSMutableString *source = [NSMutableString stringWithString:
        @"tell application \"Finder\"\n"];
    if (rootURL != nil)
        [source appendFormat:@"open POSIX file %@\n",
            NSWorkspaceAppleScriptString(rootURL.path)];
    for (NSURL *url in urls) {
        if (!url.isFileURL)
            return NO;
        [source appendFormat:@"reveal POSIX file %@\n",
            NSWorkspaceAppleScriptString(url.path)];
    }
    [source appendString:@"activate\nend tell"];
    return NSWorkspaceRunFinderScript(source);
}

static BOOL NSWorkspaceMoveFilesToTrash(NSArray<NSString *> *paths)
{
    for (NSString *path in paths) {
        NSURL *resultURL = nil;
        NSError *trashError = nil;
        if (![[NSFileManager defaultManager] trashItemAtURL:
                [NSURL fileURLWithPath:path] resultingItemURL:&resultURL
                error:&trashError])
            return NO;
    }
    return YES;
}

static NSRunningApplication *NSWorkspaceApplicationForASN(CFTypeRef asn)
{
    if (asn == NULL)
        return nil;
    PearsLSCopyApplicationInformationItemFn copyItem =
        (PearsLSCopyApplicationInformationItemFn)dlsym(RTLD_DEFAULT,
            "_LSCopyApplicationInformationItem");
    PearsLSApplicationPIDKeyAddress pidKeyAddress =
        (PearsLSApplicationPIDKeyAddress)dlsym(RTLD_DEFAULT, "_kLSPIDKey");
    Class runningClass = NSClassFromString(@"NSRunningApplication");
    SEL factory = sel_registerName("runningApplicationWithProcessIdentifier:");
    if (copyItem == NULL || pidKeyAddress == NULL || *pidKeyAddress == NULL ||
        runningClass == Nil || ![runningClass respondsToSelector:factory])
        return nil;
    CFTypeRef pidValue = copyItem(0, asn, *pidKeyAddress);
    int pid = pidValue != NULL ? [(__bridge id)pidValue intValue] : 0;
    if (pidValue != NULL)
        CFRelease(pidValue);
    return pid > 0 ?
        ((id (*)(id, SEL, int))objc_msgSend)(runningClass, factory, pid) : nil;
}

static NSURL *NSWorkspaceValidatedURL(id url)
{
    if (![url isKindOfClass:[NSURL class]])
        return nil;
    NSURL *absoluteURL = [url absoluteURL];
    if (absoluteURL == nil || absoluteURL.scheme.length == 0)
        return nil;
    return absoluteURL;
}

static NSError *NSWorkspaceErrorFromStatus(OSStatus status)
{
    return [NSError errorWithDomain:@"NSOSStatusErrorDomain" code:status
        userInfo:@{}];
}

@protocol NSWorkspaceContentTypeProviding
- (NSString *)identifier;
@end

@interface NSWorkspace ()
- (void)_publishApplicationChanges:(NSArray<NSRunningApplication *> *)apps;
- (void)_refreshApplicationsFromLaunchServices;
@end

static void NSWorkspaceLaunchServicesNotification(CFNotificationCenterRef center,
    void *observer, CFStringRef name, const void *object, CFDictionaryRef info)
{
    (void)center;
    (void)name;
    (void)object;
    (void)info;
    NSWorkspace *workspace = (__bridge NSWorkspace *)observer;
    if (name != NULL && CFStringCompare(name,
            CFSTR("com.apple.loginwindow.screensDidSleep"), 0) == kCFCompareEqualTo) {
        [[workspace notificationCenter] postNotificationName:
            @"NSWorkspaceScreensDidSleepNotification" object:workspace];
        return;
    }
    if (name != NULL && CFStringCompare(name,
            CFSTR("com.apple.loginwindow.screensDidWake"), 0) == kCFCompareEqualTo) {
        [[workspace notificationCenter] postNotificationName:
            @"NSWorkspaceScreensDidWakeNotification" object:workspace];
        return;
    }
    [workspace _refreshApplicationsFromLaunchServices];
}

static CFStringRef NSWorkspaceContentTypeIdentifier(id type)
{
    if ([type isKindOfClass:[NSString class]])
        return (__bridge CFStringRef)type;
    if ([type respondsToSelector:@selector(identifier)] &&
        [[(id<NSWorkspaceContentTypeProviding>)type identifier]
            isKindOfClass:[NSString class]])
        return (__bridge CFStringRef)
            [(id<NSWorkspaceContentTypeProviding>)type identifier];
    return NULL;
}

@implementation NSWorkspace

+ (instancetype)sharedWorkspace
{
    @synchronized(self) {
        if (NSSharedWorkspace == nil)
            NSSharedWorkspace = [[self alloc] init];
    }
    return NSSharedWorkspace;
}

- (NSNotificationCenter *)notificationCenter
{
    @synchronized (self) {
        if (notificationCenter == nil)
            notificationCenter = [NSNotificationCenter defaultCenter];
        return notificationCenter;
    }
}

- (NSArray<NSString *> *)fileLabels
{
    return @[@"None", @"Gray", @"Green", @"Purple", @"Blue", @"Yellow",
        @"Red", @"Orange"];
}

- (NSArray *)fileLabelColors
{
    return @[
        [NSColor clearColor],
        [NSColor grayColor],
        [NSColor greenColor],
        [NSColor colorWithCalibratedRed:0.62 green:0.36 blue:0.72 alpha:1.0],
        [NSColor blueColor],
        [NSColor colorWithCalibratedRed:0.96 green:0.79 blue:0.18 alpha:1.0],
        [NSColor redColor],
        [NSColor colorWithCalibratedRed:0.96 green:0.48 blue:0.15 alpha:1.0]
    ];
}

- (BOOL)accessibilityDisplayShouldUseGrayscale { return NO; }
- (BOOL)accessibilityDisplayShouldShowToolbarButtonShapes { return NO; }
- (BOOL)accessibilityDisplayShouldReduceAnimatedImages { return NO; }
- (BOOL)accessibilityDisplayShouldReduceHoverReveal { return NO; }
- (BOOL)accessibilityDisplayShouldShowWindowTitlebarIcons { return NO; }
- (BOOL)accessibilityDisplayShouldIncreaseContrast { return NO; }
- (BOOL)accessibilityDisplayShouldDifferentiateWithoutColor { return NO; }
- (BOOL)accessibilityDisplayShouldReduceTransparency { return NO; }
- (BOOL)accessibilityDisplayShouldReduceMotion { return NO; }
- (BOOL)accessibilityDisplayShouldInvertColors { return NO; }
- (BOOL)isVoiceOverEnabled { return NO; }
- (BOOL)isSwitchControlEnabled { return NO; }
- (NSImage *)_defaultDocumentIcon
{
    PearsLSCopyIconForURLFn copyIcon = (PearsLSCopyIconForURLFn)dlsym(
        RTLD_DEFAULT, "_LSCopyIconForURL");
    if (copyIcon == NULL)
        return nil;
    NSURL *iconURL = [NSURL fileURLWithPath:
        @"/System/Library/CoreServices/CoreTypes.bundle/Contents/Resources/GenericDocumentIcon.icns"];
    CGImageRef icon = copyIcon((__bridge CFURLRef)iconURL, 0);
    if (icon == NULL)
        return nil;
    NSImage *image = [[NSImage alloc] initWithCGImage:icon
        size:NSMakeSize((CGFloat)CGImageGetWidth(icon),
            (CGFloat)CGImageGetHeight(icon))];
    CGImageRelease(icon);
    return image;
}
- (NSRunningApplication *)menuBarOwningApplication
{
    typedef CFTypeRef (*PearsLSCopyMenuBarOwnerFn)(int);
    PearsLSCopyMenuBarOwnerFn copyOwner =
        (PearsLSCopyMenuBarOwnerFn)dlsym(RTLD_DEFAULT,
            "_LSCopyMenuBarOwnerApplication");
    if (copyOwner == NULL)
        copyOwner = (PearsLSCopyMenuBarOwnerFn)dlsym(RTLD_DEFAULT,
            "_LSCopyMenuBarOwner");
    CFTypeRef owner = copyOwner != NULL ? copyOwner(0) : NULL;
    if (owner == NULL)
        return nil;
    CFArrayRef owners = CFArrayCreate(kCFAllocatorDefault,
        (const void **)&owner, 1, &kCFTypeArrayCallBacks);
    CFRelease(owner);
    if (owners == NULL)
        return nil;
    NSRunningApplication *application = [[self _applicationsForASNs:owners]
        firstObject];
    CFRelease(owners);
    return application;
}

- (NSArray<NSRunningApplication *> *)_applicationsForASNs:(CFArrayRef)asns
{
    if (asns == NULL)
        return @[];
    NSMutableArray *result = [NSMutableArray array];
    for (CFIndex index = 0; index < CFArrayGetCount(asns); index++) {
        CFTypeRef asn = CFArrayGetValueAtIndex(asns, index);
        NSRunningApplication *app = NSWorkspaceApplicationForASN(asn);
        if (app != nil)
            [result addObject:app];
    }
    return [result copy];
}

- (NSRunningApplication *)frontmostApplication
{
    PearsLSCopyFrontApplicationFn front =
        (PearsLSCopyFrontApplicationFn)dlsym(RTLD_DEFAULT,
            "_LSCopyFrontApplication");
    if (front == NULL)
        return nil;
    CFTypeRef asn = front(0);
    if (asn == NULL)
        return nil;
    NSRunningApplication *application = NSWorkspaceApplicationForASN(asn);
    CFRelease(asn);
    return application;
}

- (NSArray<NSRunningApplication *> *)runningApplications
{
    if (objc_getAssociatedObject(self, &NSWorkspaceLifecycleObserverKey) == nil) {
        objc_setAssociatedObject(self, &NSWorkspaceLifecycleObserverKey, @YES,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        CFNotificationCenterRef center =
            CFNotificationCenterGetDistributedCenter();
        if (center != NULL) {
            CFNotificationCenterAddObserver(center, (__bridge const void *)self,
                NSWorkspaceLaunchServicesNotification,
                CFSTR("com.apple.LaunchServices.applicationLaunched"), NULL,
                CFNotificationSuspensionBehaviorDeliverImmediately);
            CFNotificationCenterAddObserver(center, (__bridge const void *)self,
                NSWorkspaceLaunchServicesNotification,
                CFSTR("com.apple.LaunchServices.applicationTerminated"), NULL,
                CFNotificationSuspensionBehaviorDeliverImmediately);
            CFNotificationCenterAddObserver(center, (__bridge const void *)self,
                NSWorkspaceLaunchServicesNotification,
                CFSTR("com.apple.loginwindow.screensDidSleep"), NULL,
                CFNotificationSuspensionBehaviorDeliverImmediately);
            CFNotificationCenterAddObserver(center, (__bridge const void *)self,
                NSWorkspaceLaunchServicesNotification,
                CFSTR("com.apple.loginwindow.screensDidWake"), NULL,
                CFNotificationSuspensionBehaviorDeliverImmediately);
        }
    }
    PearsLSCopyMatchingApplicationsFn matching =
        (PearsLSCopyMatchingApplicationsFn)dlsym(RTLD_DEFAULT,
            "_LSCopyMatchingApplications");
    if (matching != NULL) {
        CFArrayRef asns = matching(0, NULL);
        NSArray *apps = [self _applicationsForASNs:asns];
        if (asns != NULL)
            CFRelease(asns);
        [self _publishApplicationChanges:apps];
        return apps;
    }
    NSArray *fallback = objc_getAssociatedObject(self,
        &NSWorkspaceRunningApplicationsKey);
    NSArray *apps = fallback ?: @[];
    [self _publishApplicationChanges:apps];
    return apps;
}

- (void)_refreshApplicationsFromLaunchServices
{
    PearsLSCopyMatchingApplicationsFn matching =
        (PearsLSCopyMatchingApplicationsFn)dlsym(RTLD_DEFAULT,
            "_LSCopyMatchingApplications");
    if (matching == NULL)
        return;
    CFArrayRef asns = matching(0, NULL);
    NSArray *apps = [self _applicationsForASNs:asns];
    if (asns != NULL)
        CFRelease(asns);
    [self _publishApplicationChanges:apps];
}

- (void)_publishApplicationChanges:(NSArray<NSRunningApplication *> *)apps
{
    @synchronized (self) {
        NSArray *previous = objc_getAssociatedObject(self,
            &NSWorkspacePreviousApplicationsKey);
        if (previous == nil) {
            objc_setAssociatedObject(self, &NSWorkspacePreviousApplicationsKey,
                apps, OBJC_ASSOCIATION_COPY_NONATOMIC);
            return;
        }
        NSMutableDictionary *oldByPID = [NSMutableDictionary dictionary];
        NSMutableDictionary *newByPID = [NSMutableDictionary dictionary];
        for (NSRunningApplication *application in previous)
            oldByPID[@(application.processIdentifier)] = application;
        for (NSRunningApplication *application in apps)
            newByPID[@(application.processIdentifier)] = application;
        for (NSNumber *pid in newByPID) {
            if (oldByPID[pid] == nil)
                [[self notificationCenter] postNotificationName:
                    @"NSWorkspaceDidLaunchApplicationNotification" object:self
                    userInfo:@{@"NSWorkspaceApplicationKey": newByPID[pid]}];
        }
        for (NSNumber *pid in oldByPID) {
            if (newByPID[pid] == nil)
                [[self notificationCenter] postNotificationName:
                    @"NSWorkspaceDidTerminateApplicationNotification" object:self
                    userInfo:@{@"NSWorkspaceApplicationKey": oldByPID[pid]}];
        }
        objc_setAssociatedObject(self, &NSWorkspacePreviousApplicationsKey,
            apps, OBJC_ASSOCIATION_COPY_NONATOMIC);
    }
}

- (BOOL)openFile:(NSString *)file withApplication:(NSString *)application
{
    if (![file isKindOfClass:[NSString class]] || ![file hasPrefix:@"/"])
        return NO;
    NSURL *applicationURL = [application isKindOfClass:[NSString class]] ?
        [self URLForApplicationWithBundleIdentifier:application] : nil;
    if (applicationURL == nil && [application isKindOfClass:[NSString class]])
        applicationURL = [NSURL fileURLWithPath:application];
    if (applicationURL == nil)
        return [self openFile:file];
    NSError *error = nil;
    (void)[self openURLs:@[[NSURL fileURLWithPath:file]]
        withApplicationAtURL:applicationURL options:0 configuration:nil
        error:&error];
    return error == nil;
}

- (BOOL)openFile:(NSString *)file withApplication:(NSString *)application
        andArguments:(NSArray<NSString *> *)arguments
{
    if (![arguments isKindOfClass:[NSArray class]])
        return NO;
    for (id argument in arguments)
        if (![argument isKindOfClass:[NSString class]])
            return NO;
    // This compatibility path has no LaunchServices argument channel. Never
    // claim success while dropping caller-supplied process arguments.
    if (arguments.count != 0)
        return NO;
    return [self openFile:file withApplication:application];
}

- (NSArray<NSURL *> *)recycleURLs:(NSArray<NSURL *> *)urls
    resultingURLs:(NSArray<NSURL *> **)resultingURLs error:(NSError **)error
{
    if (resultingURLs != NULL)
        *resultingURLs = nil;
    if (error != NULL)
        *error = nil;
    if (![urls isKindOfClass:[NSArray class]] || urls.count == 0) {
        if (error != NULL)
            *error = NSWorkspaceErrorFromStatus(paramErr);
        return nil;
    }
    NSMutableArray<NSURL *> *results = [NSMutableArray arrayWithCapacity:urls.count];
    for (id url in urls) {
        NSURL *valid = NSWorkspaceValidatedURL(url);
        if (valid == nil || !valid.isFileURL) {
            if (error != NULL)
                *error = NSWorkspaceErrorFromStatus(paramErr);
            return nil;
        }
        NSURL *resultURL = nil;
        NSError *trashError = nil;
        if (![[NSFileManager defaultManager] trashItemAtURL:valid
                resultingItemURL:&resultURL error:&trashError]) {
            if (error != NULL)
                *error = trashError ?: NSWorkspaceErrorFromStatus(paramErr);
            return nil;
        }
        if (resultURL != nil)
            [results addObject:resultURL];
    }
    if (resultingURLs != NULL)
        *resultingURLs = [results copy];
    return [results copy];
}

- (BOOL)emptyTrash
{
    // Retain the Finder AppleScript path: it is the only available public
    // system operation that empties the user's Trash rather than deleting it.
    return NSWorkspaceRunFinderScript(
        @"tell application \"Finder\" to empty the trash");
}

- (BOOL)performFileOperation:(NSString *)operation source:(NSString *)source
                destination:(NSString *)destination files:(NSArray<NSString *> *)files
                        tag:(NSInteger *)tag
{
    if (![operation isKindOfClass:[NSString class]] ||
        ![source isKindOfClass:[NSString class]] ||
        ![destination isKindOfClass:[NSString class]] ||
        ![files isKindOfClass:[NSArray class]])
        return NO;
    if (files.count == 0)
        return NO;
    NSString *serviceName = operation;
    if ([operation isEqualToString:@"NSWorkspaceCopyOperation"])
        serviceName = @"Copy";
    else if ([operation isEqualToString:@"NSWorkspaceMoveOperation"])
        serviceName = @"Move";
    else if ([operation isEqualToString:@"NSWorkspaceLinkOperation"])
        serviceName = @"Make Alias";
    else if ([operation isEqualToString:@"NSWorkspaceRecycleOperation"])
        serviceName = @"Move to Trash";
    BOOL copyOperation = [operation isEqualToString:@"NSWorkspaceCopyOperation"];
    BOOL moveOperation = [operation isEqualToString:@"NSWorkspaceMoveOperation"];
    BOOL renameOperation = [operation isEqualToString:@"NSWorkspaceRenameOperation"];
    BOOL duplicateOperation =
        [operation isEqualToString:@"NSWorkspaceDuplicateOperation"];
    BOOL recycleOperation =
        [operation isEqualToString:@"NSWorkspaceRecycleOperation"];
    if (copyOperation || moveOperation || renameOperation || duplicateOperation) {
        if (renameOperation && files.count != 1)
            return NO;
        for (NSString *name in files) {
            NSString *from = [source stringByAppendingPathComponent:name];
            NSString *toName = name;
            if (renameOperation || duplicateOperation) {
                if ([destination length] == 0)
                    return NO;
                toName = destination;
            }
            NSString *to = [destination stringByAppendingPathComponent:toName];
            if (copyOperation || duplicateOperation) {
                NSError *copyError = nil;
                if (![[NSFileManager defaultManager] copyItemAtPath:from
                        toPath:to error:&copyError])
                    return NO;
            } else if (rename(from.fileSystemRepresentation,
                    to.fileSystemRepresentation) != 0) {
                return NO;
            }
        }
        if (tag != NULL)
            *tag = 1;
        return YES;
    }
    // Prefer Finder's service for recycle operations so it can preserve undo
    // metadata; fall back to NSFileManager's system trash API when unavailable.
    Class pasteboardClass = NSClassFromString(@"NSPasteboard");
    SEL general = sel_registerName("generalPasteboard");
    SEL clear = sel_registerName("clearContents");
    SEL write = sel_registerName("writeObjects:");
    if (pasteboardClass == Nil || ![pasteboardClass respondsToSelector:general]) {
        BOOL movedToTrash = recycleOperation &&
            NSWorkspaceMoveFilesToTrash(files);
        if (movedToTrash && tag != NULL)
            *tag = 1;
        return movedToTrash;
    }
    id pasteboard = ((id (*)(id, SEL))objc_msgSend)(pasteboardClass, general);
    if (pasteboard == nil)
        return NO;
    NSMutableArray *paths = [NSMutableArray arrayWithCapacity:files.count];
    for (id file in files) {
        if (![file isKindOfClass:[NSString class]] ||
            [(NSString *)file length] == 0 ||
            ![(NSString *)file hasPrefix:@"/"])
            return NO;
        [paths addObject:file];
    }
    if ([pasteboard respondsToSelector:clear])
        ((void (*)(id, SEL))objc_msgSend)(pasteboard, clear);
    SEL declareTypes = sel_registerName("declareTypes:owner:");
    if ([pasteboard respondsToSelector:declareTypes]) {
        NSArray *types = @[@"NSFilenamesPboardType"];
        ((NSInteger (*)(id, SEL, id, id))objc_msgSend)(pasteboard,
            declareTypes, types, nil);
        SEL setPropertyList = sel_registerName("setPropertyList:forType:");
        if ([pasteboard respondsToSelector:setPropertyList])
            ((BOOL (*)(id, SEL, id, id))objc_msgSend)(pasteboard,
                setPropertyList, paths, @"NSFilenamesPboardType");
    }
    if ([pasteboard respondsToSelector:write])
        (void)((BOOL (*)(id, SEL, id))objc_msgSend)(pasteboard, write, paths);
    SEL performService = sel_registerName("performService:withPasteboard:");
    if ([pasteboard respondsToSelector:performService]) {
        BOOL succeeded = ((BOOL (*)(id, SEL, id, id))objc_msgSend)(pasteboard,
            performService, serviceName, pasteboard);
        if (succeeded && tag != NULL)
            *tag = 1;
        if (!succeeded && recycleOperation) {
            succeeded = NSWorkspaceMoveFilesToTrash(paths);
            if (!succeeded)
                return NO;
            if (tag != NULL)
                *tag = 1;
            return YES;
        }
        return succeeded;
    }
    PearsNSPerformServiceFn perform =
        (PearsNSPerformServiceFn)dlsym(RTLD_DEFAULT, "_NSPerformService");
    if (perform == NULL) {
        BOOL movedToTrash = recycleOperation &&
            NSWorkspaceMoveFilesToTrash(paths);
        if (movedToTrash && tag != NULL)
            *tag = 1;
        return movedToTrash;
    }
    perform((__bridge CFStringRef)serviceName, (__bridge CFTypeRef)pasteboard);
    if (tag != NULL)
        *tag = 1;
    return YES;
}

- (BOOL)openURL:(NSURL *)url
{
    NSURL *absoluteURL = NSWorkspaceValidatedURL(url);
    if (absoluteURL == nil)
        return NO;
    CFURLRef target = (__bridge CFURLRef)absoluteURL;
    CFArrayRef targets = CFArrayCreate(kCFAllocatorDefault,
        (const void **)&target, 1, &kCFTypeArrayCallBacks);
    if (targets == NULL)
        return NO;
    LSLaunchURLSpec spec = {0};
    spec.itemURLs = targets;
    spec.launchFlags = kLSLaunchDefaults;
    OSStatus status = LSOpenFromURLSpec(&spec, NULL);
    CFRelease(targets);
    return status == noErr;
}

- (BOOL)openFile:(NSString *)file
{
    if (![file isKindOfClass:[NSString class]] || file.length == 0 ||
        ![file hasPrefix:@"/"])
        return NO;

    const char *filesystemPath = file.fileSystemRepresentation;
    if (filesystemPath == NULL)
        return NO;
    CFURLRef fileURL = CFURLCreateFromFileSystemRepresentation(
        kCFAllocatorDefault, (const UInt8 *)filesystemPath,
        (CFIndex)strlen(filesystemPath), true);
    if (fileURL == NULL)
        return NO;

    BOOL opened = [self openURL:(__bridge NSURL *)fileURL];
    CFRelease(fileURL);
    return opened;
}

- (void)openURL:(NSURL *)url configuration:(id)configuration
    completionHandler:(void (^)(NSRunningApplication *, NSError *))handler
{
    (void)configuration;
    NSURL *absoluteURL = NSWorkspaceValidatedURL(url);
    if (absoluteURL == nil) {
        if (handler != nil)
            handler(nil, NSWorkspaceErrorFromStatus(paramErr));
        return;
    }

    PearsLSOpenURLWithCompletionHandlerFn openWithCompletion =
        (PearsLSOpenURLWithCompletionHandlerFn)dlsym(RTLD_DEFAULT,
            "_LSOpenURLWithCompletionHandler");
    if (openWithCompletion != NULL) {
        openWithCompletion((__bridge CFURLRef)absoluteURL, NULL,
            ^(CFTypeRef application, CFErrorRef error) {
                if (handler != nil) {
                    NSError *openError = error != NULL ?
                        CFBridgingRelease(CFRetain(error)) : nil;
                    NSRunningApplication *runningApplication =
                        NSWorkspaceApplicationForASN(application);
                    if (openError == nil && runningApplication == nil)
                        openError = NSWorkspaceErrorFromStatus(
                            kLSApplicationNotFoundErr);
                    if (openError == nil) {
                        [[self notificationCenter] postNotificationName:
                            @"NSWorkspaceDidLaunchApplicationNotification"
                            object:self userInfo:@{
                                @"NSWorkspaceApplicationKey":
                                    runningApplication
                            }];
                    }
                    handler(runningApplication, openError);
                }
            });
        return;
    }

    CFURLRef target = (__bridge CFURLRef)absoluteURL;
    CFArrayRef targets = CFArrayCreate(kCFAllocatorDefault,
        (const void **)&target, 1, &kCFTypeArrayCallBacks);
    if (targets == NULL) {
        if (handler != nil)
            handler(nil, NSWorkspaceErrorFromStatus(memFullErr));
        return;
    }
    LSLaunchURLSpec spec = {0};
    spec.itemURLs = targets;
    spec.launchFlags = kLSLaunchDefaults;
    OSStatus status = LSOpenFromURLSpec(&spec, NULL);
    CFRelease(targets);
    NSError *openError = status == noErr ? nil :
        NSWorkspaceErrorFromStatus(status);
    if (handler != nil)
        handler(nil, openError);
}

- (id)openURLs:(NSArray<NSURL *> *)urls
    withApplicationAtURL:(NSURL *)applicationURL
    options:(unsigned long long)options configuration:(id)configuration
    error:(NSError **)error
{
    if (error != NULL)
        *error = nil;
    if (![urls isKindOfClass:[NSArray class]]) {
        if (error != NULL)
            *error = NSWorkspaceErrorFromStatus(paramErr);
        return nil;
    }

    NSMutableArray<NSURL *> *validatedURLs = [NSMutableArray arrayWithCapacity:
        urls.count];
    for (id url in urls) {
        NSURL *absoluteURL = NSWorkspaceValidatedURL(url);
        if (absoluteURL == nil) {
            if (error != NULL)
                *error = NSWorkspaceErrorFromStatus(paramErr);
            return nil;
        }
        [validatedURLs addObject:absoluteURL];
    }

    NSURL *validatedApplicationURL = nil;
    if (applicationURL != nil) {
        validatedApplicationURL = NSWorkspaceValidatedURL(applicationURL);
        if (validatedApplicationURL == nil) {
            if (error != NULL)
                *error = NSWorkspaceErrorFromStatus(paramErr);
            return nil;
        }
    }

    if (validatedURLs.count == 0) {
        if (error != NULL)
            *error = NSWorkspaceErrorFromStatus(paramErr);
        return nil;
    }

    CFMutableArrayRef targets = CFArrayCreateMutable(kCFAllocatorDefault,
        (CFIndex)validatedURLs.count, &kCFTypeArrayCallBacks);
    if (targets == NULL) {
        if (error != NULL)
            *error = NSWorkspaceErrorFromStatus(memFullErr);
        return nil;
    }
    for (NSURL *targetURL in validatedURLs)
        CFArrayAppendValue(targets, (__bridge CFURLRef)targetURL);
    LSLaunchURLSpec spec = {0};
    spec.appURL = validatedApplicationURL != nil ?
        (__bridge CFURLRef)validatedApplicationURL : NULL;
    spec.itemURLs = targets;
    spec.launchFlags = (LSLaunchFlags)options;
    OSStatus status = LSOpenFromURLSpec(&spec, NULL);
    CFRelease(targets);
    if (status != noErr && error != NULL)
        *error = NSWorkspaceErrorFromStatus(status);
    // LaunchServices does not expose a process handle from this synchronous
    // API. The operation result is therefore represented by its error output.
    (void)configuration;
    return nil;
}

- (NSImage *)iconForFile:(NSString *)file
{
    if (![file isKindOfClass:[NSString class]] || file.length == 0 ||
        ![file hasPrefix:@"/"])
        return nil;

    NSURL *fileURL = [NSURL fileURLWithPath:file];
    if (fileURL == nil)
        return nil;
    PearsLSCopyIconForURLFn copyIcon = (PearsLSCopyIconForURLFn)dlsym(
        RTLD_DEFAULT, "_LSCopyIconForURL");
    if (copyIcon != NULL) {
        CGImageRef icon = copyIcon((__bridge CFURLRef)fileURL, 0);
        if (icon != NULL) {
            NSImage *image = [[NSImage alloc] initWithCGImage:icon
                size:NSMakeSize((CGFloat)CGImageGetWidth(icon),
                    (CGFloat)CGImageGetHeight(icon))];
            CGImageRelease(icon);
            return image;
        }
    }
    PearsLSBindingCreateWithURLFn createBinding =
        (PearsLSBindingCreateWithURLFn)dlsym(RTLD_DEFAULT,
            "_LSBindingCreateWithURL");
    CFTypeRef binding = createBinding != NULL ?
        createBinding(kCFAllocatorDefault, (__bridge CFURLRef)fileURL) : NULL;
    id iconSource = binding != NULL ? CFBridgingRelease(binding) : fileURL;
    return [[NSImage alloc] initWithContentsOfURL:iconSource];
}

- (NSString *)absolutePathForAppBundleWithIdentifier:(NSString *)identifier
{
    NSURL *applicationURL =
        [self URLForApplicationWithBundleIdentifier:identifier];
    return applicationURL.isFileURL ? applicationURL.path : nil;
}

- (NSURL *)URLForApplicationToOpenURL:(NSURL *)url
{
    NSURL *absoluteURL = NSWorkspaceValidatedURL(url);
    if (absoluteURL == nil)
        return nil;
    CFURLRef applicationURL = LSCopyDefaultApplicationURLForURL(
        (__bridge CFURLRef)absoluteURL, kLSRolesAll, NULL);
    return CFBridgingRelease(applicationURL);
}

- (NSURL *)URLForApplicationToOpenContentType:(id)type
{
    CFStringRef identifier = NSWorkspaceContentTypeIdentifier(type);
    if (identifier == NULL)
        return nil;
    CFURLRef applicationURL = LSCopyDefaultApplicationURLForContentType(
        identifier, kLSRolesAll, NULL);
    return CFBridgingRelease(applicationURL);
}

- (NSURL *)URLForApplicationWithBundleIdentifier:(NSString *)identifier
{
    if (identifier.length == 0)
        return nil;
    CFArrayRef applicationURLs = LSCopyApplicationURLsForBundleIdentifier(
        (__bridge CFStringRef)identifier, NULL);
    NSArray *urls = CFBridgingRelease(applicationURLs);
    return urls.firstObject;
}

- (NSString *)fullPathForApplication:(NSString *)application
{
    if (![application isKindOfClass:[NSString class]] ||
        application.length == 0)
        return nil;

    if ([application rangeOfString:@"/"].location != NSNotFound)
        return nil;

    CFURLRef applicationURL = NULL;
    OSStatus status = LSFindApplicationForInfo(0,
        (__bridge CFStringRef)application, NULL, NULL, &applicationURL);
    if (status != noErr || applicationURL == NULL) {
        if (applicationURL != NULL) {
            CFRelease(applicationURL);
            applicationURL = NULL;
        }
        status = LSFindApplicationForInfo(0, NULL,
            (__bridge CFStringRef)application, NULL, &applicationURL);
    }

    if (status != noErr || applicationURL == NULL) {
        if (applicationURL != NULL)
            CFRelease(applicationURL);
        return nil;
    }
    CFStringRef path = CFURLCopyFileSystemPath(applicationURL,
        kCFURLPOSIXPathStyle);
    CFRelease(applicationURL);
    return CFBridgingRelease(path);
}

- (NSArray<NSURL *> *)URLsForApplicationsToOpenURL:(NSURL *)url
{
    NSURL *absoluteURL = NSWorkspaceValidatedURL(url);
    if (absoluteURL == nil)
        return @[];
    CFArrayRef applicationURLs = LSCopyApplicationURLsForURL(
        (__bridge CFURLRef)absoluteURL, kLSRolesAll);
    return CFBridgingRelease(applicationURLs) ?: @[];
}

- (NSArray<NSURL *> *)URLsForApplicationsToOpenContentType:(id)type
{
    CFStringRef identifier = NSWorkspaceContentTypeIdentifier(type);
    PearsCopyApplicationURLsForContentTypeFn copyApplications =
        (PearsCopyApplicationURLsForContentTypeFn)dlsym(
            RTLD_DEFAULT, "_LSCopyApplicationURLsForContentType");
    if (identifier == NULL || copyApplications == NULL)
        return @[];
    PearsGetOpenRolesFn getOpenRoles =
        (PearsGetOpenRolesFn)dlsym(RTLD_DEFAULT, "LSGetOpenRoles");
    LSRolesMask roles = getOpenRoles != NULL ? getOpenRoles() : kLSRolesAll;
    CFArrayRef applicationURLs = copyApplications(identifier, roles, NULL);
    return CFBridgingRelease(applicationURLs) ?: @[];
}

- (NSArray<NSURL *> *)URLsForApplicationsWithBundleIdentifier:(NSString *)identifier
{
    if (identifier.length == 0)
        return @[];
    CFArrayRef applicationURLs = LSCopyApplicationURLsForBundleIdentifier(
        (__bridge CFStringRef)identifier, NULL);
    return CFBridgingRelease(applicationURLs) ?: @[];
}

- (void)activateFileViewerSelectingURLs:(NSArray<NSURL *> *)urls
{
    if (![urls isKindOfClass:[NSArray class]] || urls.count == 0)
        return;
    NSMutableArray *validatedURLs = [NSMutableArray arrayWithCapacity:urls.count];
    for (id url in urls) {
        NSURL *absoluteURL = NSWorkspaceValidatedURL(url);
        if (absoluteURL == nil)
            return;
        [validatedURLs addObject:absoluteURL];
    }
    PearsWorkspaceRevealURLsFn reveal = NSWorkspaceRevealURLsTransport();
    if (reveal != NULL) {
        CFArrayRef targets = (__bridge CFArrayRef)validatedURLs;
        (void)reveal(targets, NULL);
        return;
    }
    SEL revealSelector = sel_registerName("_activateFinderShowingURLs:");
    if ([[self class] instancesRespondToSelector:revealSelector] &&
        [self respondsToSelector:revealSelector]) {
        ((void (*)(id, SEL, id))objc_msgSend)(self, revealSelector,
            validatedURLs);
        return;
    }
    if (NSWorkspaceRevealURLsWithAppleEvents(validatedURLs, nil))
        return;
    PearsGetURLToFinderReplacementFn getFinderReplacement =
        (PearsGetURLToFinderReplacementFn)dlsym(RTLD_DEFAULT,
            "_getURLToFinderReplacement");
    NSURL *finderURL = getFinderReplacement != NULL ? getFinderReplacement() : nil;
    if (finderURL == nil) {
        return;
    }
    // Launching the Finder replacement is safer than passing unvalidated input,
    // but cannot guarantee selection. The service IPC above is authoritative.
    NSError *error = nil;
    (void)[self openURLs:validatedURLs withApplicationAtURL:finderURL
        options:0 configuration:nil error:&error];
}

- (BOOL)selectFile:(NSString *)file inFileViewerRootedAtPath:(NSString *)path
{
    if (file == nil && path == nil)
        return NO;
    if (file != nil && (![file isKindOfClass:[NSString class]] ||
        file.length == 0 || ![file hasPrefix:@"/"]))
        return NO;
    if (path != nil && (![path isKindOfClass:[NSString class]] ||
        ![path hasPrefix:@"/"]))
        return NO;

    NSURL *fileURL = nil;
    if (file != nil) {
        const char *fileSystemPath = file.fileSystemRepresentation;
        if (fileSystemPath == NULL)
            return NO;
        CFURLRef createdURL = CFURLCreateFromFileSystemRepresentation(
            kCFAllocatorDefault, (const UInt8 *)fileSystemPath,
            (CFIndex)strlen(fileSystemPath), true);
        if (createdURL == NULL)
            return NO;
        fileURL = CFBridgingRelease(createdURL);
    }

    NSURL *rootURL = nil;
    if (path != nil) {
        const char *fileSystemPath = path.fileSystemRepresentation;
        if (fileSystemPath == NULL)
            return NO;
        CFURLRef createdURL = CFURLCreateFromFileSystemRepresentation(
            kCFAllocatorDefault, (const UInt8 *)fileSystemPath,
            (CFIndex)strlen(fileSystemPath), true);
        if (createdURL == NULL)
            return NO;
        rootURL = CFBridgingRelease(createdURL);
    }

    NSArray<NSURL *> *selection = fileURL != nil ? @[fileURL] : @[];
    PearsWorkspaceRevealURLsFn reveal = NSWorkspaceRevealURLsTransport();
    if (reveal != NULL) {
        CFArrayRef targets = (__bridge CFArrayRef)selection;
        return reveal(targets, rootURL != nil ?
            (__bridge CFURLRef)rootURL : NULL) != false;
    }

    // Resolve the workspace class at runtime: some hosts expose these service
    // selectors on their NSWorkspace implementation without exporting the
    // corresponding C transport symbol.
    Class workspaceClass = NSClassFromString(@"NSWorkspace");
    SEL serviceSelector = sel_registerName(
        "_selectURLs:inFileViewerRootedAtURL:");
    if (workspaceClass != Nil &&
        [workspaceClass instancesRespondToSelector:serviceSelector] &&
        [self respondsToSelector:serviceSelector]) {
        ((void (*)(id, SEL, id, id))objc_msgSend)(self, serviceSelector,
            selection, rootURL);
        return YES;
    }
    SEL revealSelector = sel_registerName("_activateFinderShowingURLs:");
    if (workspaceClass != Nil &&
        [workspaceClass instancesRespondToSelector:revealSelector] &&
        [self respondsToSelector:revealSelector]) {
        ((void (*)(id, SEL, id))objc_msgSend)(self, revealSelector, selection);
        return YES;
    }
    if (NSWorkspaceRevealURLsWithAppleEvents(selection, rootURL))
        return YES;
    PearsGetURLToFinderReplacementFn getFinderReplacement =
        (PearsGetURLToFinderReplacementFn)dlsym(RTLD_DEFAULT,
            "_getURLToFinderReplacement");
    NSURL *finderURL = getFinderReplacement != NULL ?
        getFinderReplacement() : nil;
    if (finderURL != nil) {
        // Launching Finder is a safe fallback, but does not convey selection or
        // rootURL, so never report it as a successful selection operation.
        NSError *error = nil;
        (void)[self openURLs:selection withApplicationAtURL:finderURL
            options:0 configuration:nil error:&error];
        return NO;
    }
    return NSWorkspaceRevealURLsWithAppleEvents(selection, rootURL);
}

- (void)noteFileSystemChanged
{
    [self noteFileSystemChanged:nil];
}

- (void)noteFileSystemChanged:(NSString *)path
{
    if (![path isKindOfClass:[NSString class]] || path.length == 0)
        return;
    PearsFNNotifyByPathFn notifyByPath =
        (PearsFNNotifyByPathFn)dlsym(RTLD_DEFAULT, "FNNotifyByPath");
    if (notifyByPath == NULL)
        return;
    // Notify both the platform file-notification service and local observers.
    notifyByPath((__bridge CFStringRef)path, true, NULL);
    [[self notificationCenter] postNotificationName:
        @"NSWorkspaceDidChangeFileSystemNotification" object:self
        userInfo:@{@"path": [path copy]}];
}

- (void)noteUserDefaultsChanged
{
    // Tahoe's implementation is a no-op; keep this compatibility hook inert.
}

- (void)dealloc
{
    if (objc_getAssociatedObject(self, &NSWorkspaceLifecycleObserverKey) != nil) {
        CFNotificationCenterRef center =
            CFNotificationCenterGetDistributedCenter();
        if (center != NULL)
            CFNotificationCenterRemoveObserver(center, (__bridge const void *)self,
                NULL, NULL);
        objc_setAssociatedObject(self, &NSWorkspaceLifecycleObserverKey, nil,
            OBJC_ASSOCIATION_ASSIGN);
    }
}

@end
