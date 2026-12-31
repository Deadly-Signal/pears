// SPDX-License-Identifier: MIT
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSHelpManager.h>
#import <AppKit/NSSound.h>
#import <AppKit/NSDesktopConstants.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSLock.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSNotification.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <dlfcn.h>
#include <stdlib.h>
#include <unistd.h>
#include "window/window_events.h"

NSApplication *NSApp;
NSString *const NSApplicationWillTerminateNotification =
    @"NSApplicationWillTerminateNotification";
NSString *const NSApplicationDidTerminateNotification =
    @"NSApplicationDidTerminateNotification";

@interface NSEvent (PearsWindowAssociation)
- (void)pearsSetWindow:(NSWindow *)window;
@end

static char PearsApplicationEventQueueKey;
static char PearsApplicationEventWindowsKey;
static char PearsApplicationEventConditionKey;
static char PearsApplicationModalStackKey;
static char PearsApplicationModalSessionsKey;
static char PearsApplicationActivationPolicyKey;
static char PearsApplicationPresentationOptionsKey;
static char PearsApplicationOrderedWindowsKey;
static char PearsApplicationTerminationPendingKey;
static char PearsApplicationHiddenWindowsKey;
static char PearsApplicationDockMenuKey;
static char PearsApplicationServicesMenuKey;
static char PearsApplicationWindowsMenuKey;
static char PearsApplicationServicesProviderKey;
static char PearsApplicationServiceSendTypesKey;
static char PearsApplicationServiceReturnTypesKey;
static char PearsApplicationUpdatingWindowsMenuKey;

@interface PearsApplicationWeakReference : NSObject
@property (nonatomic, weak) id object;
@end
@implementation PearsApplicationWeakReference
@end

static BOOL PearsPresentationOptionsAreValid(NSApplicationPresentationOptions options)
{
    const NSApplicationPresentationOptions known =
        NSApplicationPresentationAutoHideDock | NSApplicationPresentationHideDock |
        NSApplicationPresentationAutoHideMenuBar | NSApplicationPresentationHideMenuBar |
        NSApplicationPresentationDisableAppleMenu |
        NSApplicationPresentationDisableProcessSwitching |
        NSApplicationPresentationDisableForceQuit |
        NSApplicationPresentationDisableSessionTermination |
        NSApplicationPresentationDisableHideApplication |
        NSApplicationPresentationDisableMenuBarTransparency;
    if ((options & ~known) != 0)
        return NO;
    if ((options & NSApplicationPresentationAutoHideDock) != 0 &&
        (options & NSApplicationPresentationHideDock) != 0)
        return NO;
    if ((options & NSApplicationPresentationAutoHideMenuBar) != 0 &&
        (options & NSApplicationPresentationHideMenuBar) != 0)
        return NO;
    if ((options & NSApplicationPresentationHideMenuBar) != 0 &&
        (options & NSApplicationPresentationHideDock) == 0)
        return NO;
    if ((options & NSApplicationPresentationAutoHideMenuBar) != 0 &&
        (options & (NSApplicationPresentationHideDock |
                    NSApplicationPresentationAutoHideDock)) == 0)
        return NO;
    const NSApplicationPresentationOptions dockRequired =
        NSApplicationPresentationDisableProcessSwitching |
        NSApplicationPresentationDisableForceQuit |
        NSApplicationPresentationDisableSessionTermination |
        NSApplicationPresentationDisableMenuBarTransparency;
    return (options & dockRequired) == 0 ||
        (options & (NSApplicationPresentationHideDock |
                    NSApplicationPresentationAutoHideDock)) != 0;
}

// Runtime lookup keeps AppKit usable on systems whose compatibility
// WindowServer does not yet publish these optional interfaces.
static BOOL PearsApplicationTransformProcessType(NSApplicationActivationPolicy policy)
{
    typedef int (*TransformFunction)(const void *, unsigned int);
    TransformFunction transform = (TransformFunction)dlsym(RTLD_DEFAULT,
                                                            "TransformProcessType");
    if (transform == NULL)
        return YES;
    struct { unsigned int high; unsigned int low; } process = {0, (unsigned int)getpid()};
    unsigned int type = policy == NSApplicationActivationPolicyRegular ? 1U :
        policy == NSApplicationActivationPolicyAccessory ? 4U : 2U;
    return transform(&process, type) == 0;
}

static void PearsApplicationNotifyPresentationOptions(NSApplicationPresentationOptions options)
{
    // SystemUIServer's public SetSystemUIMode is optional in pearOS. If present,
    // pass the Tahoe mode bits without making an unsupported call mandatory.
    typedef int (*SetModeFunction)(int, int, const void *);
    SetModeFunction setMode = (SetModeFunction)dlsym(RTLD_DEFAULT, "SetSystemUIMode");
    if (setMode == NULL)
        return;
    int mode = 0;
    int modeOptions = (int)(options & 0x3ffU);
    if ((options & (NSApplicationPresentationHideDock |
                    NSApplicationPresentationAutoHideDock)) != 0)
        mode |= 1;
    if ((options & (NSApplicationPresentationHideMenuBar |
                    NSApplicationPresentationAutoHideMenuBar)) != 0)
        mode |= 2;
    (void)setMode(mode, modeOptions, NULL);
}

struct _NSModalSession {
    __unsafe_unretained id x0;
    __unsafe_unretained id x1;
    struct _NSModalSession *x2;
    int x3;
    signed char x4;
    long long x5;
    unsigned long long x6;
    signed char x7;
    signed char x8;
    signed char x9;
    short x10;
    long long x11;
    __unsafe_unretained id x12;
    __unsafe_unretained id x13;
    SEL x14;
    void *x15;
    long long x16;
    __unsafe_unretained id x17;
    __unsafe_unretained void (^x18)(void);
    __unsafe_unretained id x19;
    signed char x20;
};

@interface PearsApplicationModalState : NSObject
@property (nonatomic, strong) NSWindow *window;
@property (nonatomic, strong) NSWindow *previousKeyWindow;
@property (nonatomic) NSInteger returnCode;
@property (nonatomic) unsigned long long sessionGeneration;
@property (nonatomic) BOOL finished;
@end
@implementation PearsApplicationModalState
@end

static NSMutableArray *PearsApplicationEventQueue(NSApplication *application, BOOL create)
{
    NSMutableArray *queue = objc_getAssociatedObject(application,
                                                      &PearsApplicationEventQueueKey);
    if (queue == nil && create) {
        queue = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(application, &PearsApplicationEventQueueKey, queue,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return queue;
}

static NSMapTable *PearsApplicationEventWindows(NSApplication *application, BOOL create)
{
    NSMapTable *windows = objc_getAssociatedObject(application,
                                                    &PearsApplicationEventWindowsKey);
    if (windows == nil && create) {
        windows = [NSMapTable weakToWeakObjectsMapTable];
        objc_setAssociatedObject(application, &PearsApplicationEventWindowsKey, windows,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return windows;
}

static NSCondition *PearsApplicationEventCondition(NSApplication *application, BOOL create)
{
    NSCondition *condition;
    @synchronized (application) {
        condition = objc_getAssociatedObject(application, &PearsApplicationEventConditionKey);
        if (condition == nil && create) {
            condition = [[NSCondition alloc] init];
            objc_setAssociatedObject(application, &PearsApplicationEventConditionKey, condition,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
    }
    return condition;
}

static BOOL PearsEventMatchesMask(NSEvent *event, NSEventMask mask)
{
    if (event == nil)
        return NO;
    if (mask == NSEventMaskAny)
        return YES;
    NSUInteger type = (NSUInteger)event.type;
    return type < 64 && (mask & (1ULL << type)) != 0;
}

// Key equivalents are offered to each responder after the main menu declines.
// The set also makes a malformed dynamic nextResponder chain finite.
static BOOL PearsApplicationPerformResponderKeyEquivalent(NSWindow *window,
                                                           NSEvent *event)
{
    return [window performKeyEquivalent:event];
}

static NSMutableArray *PearsApplicationModalStack(NSApplication *application, BOOL create)
{
    NSMutableArray *stack = objc_getAssociatedObject(application, &PearsApplicationModalStackKey);
    if (stack == nil && create) {
        @synchronized (application) {
            stack = objc_getAssociatedObject(application, &PearsApplicationModalStackKey);
            if (stack == nil) {
                stack = [[NSMutableArray alloc] init];
                objc_setAssociatedObject(application, &PearsApplicationModalStackKey, stack,
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
    }
    return stack;
}

static NSMutableDictionary *PearsApplicationModalSessions(NSApplication *application, BOOL create)
{
    NSMutableDictionary *sessions = objc_getAssociatedObject(application,
        &PearsApplicationModalSessionsKey);
    if (sessions == nil && create) {
        @synchronized (application) {
            sessions = objc_getAssociatedObject(application, &PearsApplicationModalSessionsKey);
            if (sessions == nil) {
                sessions = [[NSMutableDictionary alloc] init];
                objc_setAssociatedObject(application, &PearsApplicationModalSessionsKey,
                                         sessions, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
    }
    return sessions;
}

static NSValue *PearsModalSessionKey(NSModalSession session)
{
    return session == NULL ? nil : [NSValue valueWithPointer:session];
}

static NSWindow *PearsActiveSheetWindow(NSApplication *application)
{
    NSWindow *window = application.keyWindow;
    while (window.attachedSheet != nil)
        window = window.attachedSheet;
    return window.isSheet ? window : nil;
}

static BOOL PearsApplicationHasModalWindow(NSApplication *application,
                                           NSWindow *window)
{
    for (PearsApplicationModalState *state in
         PearsApplicationModalStack(application, NO)) {
        if (state.window == window)
            return YES;
    }
    return NO;
}

static NSInteger PearsModalSessionResponse(NSApplication *application,
                                            PearsApplicationModalState *state,
                                            BOOL *finished)
{
    NSInteger response;
    @synchronized (application) {
        *finished = state.finished;
        response = state.returnCode;
    }
    return response;
}

@interface NSResponder (PearsApplicationActionRouting)
- (id)targetForAction:(SEL)action to:(id)target from:(id)sender;
@end

@interface NSWindow (PearsApplicationWindowState)
- (void)pearsSetKeyWindowFlag:(BOOL)key;
- (void)pearsSetMainWindowFlag:(BOOL)main;
@end

static void PearsApplicationNotifyWindow(NSWindow *window, SEL callback,
                                         NSString *notificationName)
{
    NSNotification *notification =
        [NSNotification notificationWithName:notificationName object:window userInfo:nil];
    id delegate = window.delegate;
    if ([delegate respondsToSelector:callback])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, callback, notification);
    [[NSNotificationCenter defaultCenter] postNotification:notification];
}

@implementation NSApplication
+ (NSApplication *)sharedApplication
{
    @synchronized(self) {
        if (NSApp == nil)
            NSApp = [[self alloc] init];
        return NSApp;
    }
}
- (NSWindow *)keyWindow { return _keyWindow; }
- (NSWindow *)mainWindow { return _mainWindow; }
- (NSEvent *)currentEvent { return _currentEvent; }
- (NSMenu *)mainMenu { return _mainMenu; }
- (void)setMainMenu:(NSMenu *)menu { _mainMenu = menu; }
- (NSMenu *)windowsMenu
{
    return objc_getAssociatedObject(self, &PearsApplicationWindowsMenuKey);
}
- (void)setWindowsMenu:(NSMenu *)menu
{
    objc_setAssociatedObject(self, &PearsApplicationWindowsMenuKey, menu,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)updateWindowsItem
{
    NSMenu *menu = self.windowsMenu;
    if (menu == nil || [objc_getAssociatedObject(self,
        &PearsApplicationUpdatingWindowsMenuKey) boolValue])
        return;
    objc_setAssociatedObject(self, &PearsApplicationUpdatingWindowsMenuKey,
                             @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
        NSArray *itemsBeforeUpdate = [menu.itemArray copy];
        [menu update];
        // NSMenu owns insertion/removal of its generated window rows. Refresh
        // only rows it just inserted, leaving application-owned items intact.
        for (NSInteger index = 0; index < menu.numberOfItems; index++) {
            NSMenuItem *item = [menu itemAtIndex:index];
            if ([itemsBeforeUpdate containsObject:item])
                continue;
            id representedWindow = item.representedObject;
            if (representedWindow == nil ||
                item.action != @selector(makeKeyAndOrderFront:) ||
                ![representedWindow respondsToSelector:@selector(title)] ||
                ![representedWindow respondsToSelector:@selector(isKeyWindow)])
                continue;
            NSString *title = ((id (*)(id, SEL))objc_msgSend)(
                representedWindow, @selector(title));
            if (![title isKindOfClass:[NSString class]] || title.length == 0)
                title = @"Untitled";
            item.title = title;
            BOOL isKeyWindow = ((BOOL (*)(id, SEL))objc_msgSend)(
                representedWindow, @selector(isKeyWindow));
            item.state = isKeyWindow ? 1 : 0;
        }
    } @finally {
        objc_setAssociatedObject(self, &PearsApplicationUpdatingWindowsMenuKey,
                                 nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
- (NSMenu *)dockMenu
{
    return objc_getAssociatedObject(self, &PearsApplicationDockMenuKey);
}
- (void)setDockMenu:(NSMenu *)menu
{
    objc_setAssociatedObject(self, &PearsApplicationDockMenuKey, menu,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSMenu *)servicesMenu
{
    return objc_getAssociatedObject(self, &PearsApplicationServicesMenuKey);
}
- (void)setServicesMenu:(NSMenu *)menu
{
    objc_setAssociatedObject(self, &PearsApplicationServicesMenuKey, menu,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (id)servicesProvider
{
    PearsApplicationWeakReference *reference =
        objc_getAssociatedObject(self, &PearsApplicationServicesProviderKey);
    return reference.object;
}
- (void)setServicesProvider:(id)provider
{
    PearsApplicationWeakReference *reference = [[PearsApplicationWeakReference alloc] init];
    reference.object = provider;
    objc_setAssociatedObject(self, &PearsApplicationServicesProviderKey, reference,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)registerServicesMenuSendTypes:(NSArray *)sendTypes returnTypes:(NSArray *)returnTypes
{
    objc_setAssociatedObject(self, &PearsApplicationServiceSendTypesKey,
                             [sendTypes copy] ?: @[], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsApplicationServiceReturnTypesKey,
                             [returnTypes copy] ?: @[], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)orderFrontCharacterPalette:(id)sender
{
    (void)sender;
    SEL selector = @selector(orderFrontCharacterPalette:);
    id delegate = self.delegate;
    if ([delegate respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, selector, self);
}
- (NSMenu *)applicationDockMenu:(NSApplication *)sender
{
    id delegate = self.delegate;
    SEL selector = @selector(applicationDockMenu:);
    if ([delegate respondsToSelector:selector])
        return ((id (*)(id, SEL, id))objc_msgSend)(delegate, selector, sender);
    return self.dockMenu;
}
- (BOOL)validateMenuItem:(id)item
{
    SEL action = item == nil ? NULL : [item action];
    id target = item == nil ? nil : [item target];
    if (action == NULL)
        return NO;
    if (target == nil)
        target = [self targetForAction:action to:nil from:item];
    if (target == nil)
        return NO;
    SEL validation = @selector(validateMenuItem:);
    if ([target respondsToSelector:validation])
        return ((BOOL (*)(id, SEL, id))objc_msgSend)(target, validation, item);
    validation = @selector(validateUserInterfaceItem:);
    return ![target respondsToSelector:validation] ||
        ((BOOL (*)(id, SEL, id))objc_msgSend)(target, validation, item);
}
- (BOOL)validateUserInterfaceItem:(id)item
{
    SEL action = item == nil ? NULL : [item action];
    return action != NULL && [self targetForAction:action to:nil from:item] != nil;
}
- (id)validRequestorForSendType:(NSString *)sendType returnType:(NSString *)returnType
{
    id provider = self.servicesProvider;
    if (provider == nil)
        provider = self.keyWindow.firstResponder;
    if (provider == nil)
        return nil;

    NSArray *sendTypes = objc_getAssociatedObject(self, &PearsApplicationServiceSendTypesKey);
    NSArray *returnTypes = objc_getAssociatedObject(self, &PearsApplicationServiceReturnTypesKey);
    BOOL canSend = sendType == nil || sendType.length == 0;
    BOOL canReturn = returnType == nil || returnType.length == 0;
    if (!canSend && [provider respondsToSelector:@selector(readSelectionFromPasteboard:)])
        canSend = [sendTypes containsObject:sendType];
    if (!canReturn && [provider respondsToSelector:@selector(writeSelectionToPasteboard:)])
        canReturn = [returnTypes containsObject:returnType];
    return canSend && canReturn ? provider : nil;
}
- (void)showHelp:(id)sender
{
    [[NSHelpManager sharedHelpManager] showHelp:sender];
}
- (NSMutableArray *)pearsMutableOrderedWindows
{
    NSMutableArray *windows = objc_getAssociatedObject(self, &PearsApplicationOrderedWindowsKey);
    if (windows == nil) {
        @synchronized (self) {
            windows = objc_getAssociatedObject(self, &PearsApplicationOrderedWindowsKey);
            if (windows == nil) {
                windows = [[NSMutableArray alloc] init];
                objc_setAssociatedObject(self, &PearsApplicationOrderedWindowsKey, windows,
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
        }
    }
    return windows;
}
- (NSArray *)orderedWindows
{
    @synchronized (self) {
        return [[self pearsMutableOrderedWindows] copy];
    }
}
- (NSArray *)makeWindowsPerform:(SEL)selector inOrder:(BOOL)order
{
    if (selector == NULL)
        return @[];
    NSArray *windows = self.orderedWindows;
    NSMutableArray *results = [[NSMutableArray alloc] init];
    NSEnumerator *enumerator = order ? [windows reverseObjectEnumerator] :
        [windows objectEnumerator];
    for (NSWindow *window in enumerator) {
        if (![window respondsToSelector:selector])
            continue;
        id result = ((id (*)(id, SEL))objc_msgSend)(window, selector);
        if (result != nil)
            [results addObject:window];
    }
    return [results copy];
}
- (id)targetForAction:(SEL)action
{
    return [self targetForAction:action to:nil from:nil];
}
- (id)targetForAction:(SEL)action to:(id)target from:(id)sender
{
    if (action == NULL)
        return nil;
    if (target != nil)
        return [target respondsToSelector:action] ? target : nil;

    // AppKit starts nil-target action lookup at the key window's first
    // responder, then considers the application and its delegate.
    NSResponder *firstResponder = self.keyWindow.firstResponder;
    id resolved = [firstResponder targetForAction:action to:nil from:sender];
    if (resolved != nil)
        return resolved;
    NSWindow *keyWindow = self.keyWindow;
    resolved = [keyWindow targetForAction:action to:nil from:sender];
    if (resolved != nil)
        return resolved;
    NSWindow *mainWindow = self.mainWindow;
    if (mainWindow != nil && mainWindow != self.keyWindow) {
        resolved = [mainWindow targetForAction:action to:nil from:sender];
        if (resolved != nil)
            return resolved;
    }
    if ([self respondsToSelector:action])
        return self;
    id delegate = self.delegate;
    if ([delegate respondsToSelector:action])
        return delegate;
    id eventDelegate = _eventDelegate;
    return [eventDelegate respondsToSelector:action] ? eventDelegate : nil;
}
- (BOOL)sendAction:(SEL)action to:(id)target from:(id)sender
{
    id resolved = [self targetForAction:action to:target from:sender];
    if (resolved == nil)
        return NO;
    IMP implementation = [resolved methodForSelector:action];
    if (implementation == NULL)
        return NO;
    ((void (*)(id, SEL, id))implementation)(resolved, action, sender);
    return YES;
}
- (BOOL)tryToPerform:(SEL)action with:(id)sender
{
    id target = [self targetForAction:action to:nil from:sender];
    if (target == nil || action == NULL)
        return NO;
    IMP implementation = [target methodForSelector:action];
    if (implementation == NULL)
        return NO;
    ((void (*)(id, SEL, id))implementation)(target, action, sender);
    return YES;
}
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (NSApplicationActivationPolicy)activationPolicy
{
    NSNumber *policy = objc_getAssociatedObject(self, &PearsApplicationActivationPolicyKey);
    return policy == nil ? NSApplicationActivationPolicyRegular :
        (NSApplicationActivationPolicy)policy.integerValue;
}
- (BOOL)setActivationPolicy:(NSApplicationActivationPolicy)policy
{
    if (policy < NSApplicationActivationPolicyRegular ||
        policy > NSApplicationActivationPolicyProhibited)
        return NO;
    NSApplicationActivationPolicy previous = self.activationPolicy;
    if (previous == policy)
        return YES;
    if (!PearsApplicationTransformProcessType(policy))
        return NO;
    @synchronized (self) {
        objc_setAssociatedObject(self, &PearsApplicationActivationPolicyKey,
            [NSNumber numberWithInteger:policy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (policy == NSApplicationActivationPolicyProhibited)
        [self deactivate];
    else if (previous == NSApplicationActivationPolicyProhibited && self.isRunning)
        [self activate];
    return YES;
}
- (NSApplicationPresentationOptions)presentationOptions
{
    NSNumber *options = objc_getAssociatedObject(self,
        &PearsApplicationPresentationOptionsKey);
    return options == nil ? NSApplicationPresentationDefault :
        (NSApplicationPresentationOptions)options.unsignedLongLongValue;
}
- (void)setPresentationOptions:(NSApplicationPresentationOptions)options
{
    if (!PearsPresentationOptionsAreValid(options))
        return;
    @synchronized (self) {
        objc_setAssociatedObject(self, &PearsApplicationPresentationOptionsKey,
            [NSNumber numberWithUnsignedLongLong:options],
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    PearsApplicationNotifyPresentationOptions(options);
}
- (BOOL)isActive { @synchronized (self) { return _appFlags._active; } }
- (BOOL)isHidden { @synchronized (self) { return _appFlags._hidden; } }
- (NSApplicationOcclusionState)occlusionState
{
    if (self.isHidden)
        return 0;
    for (NSWindow *window in self.orderedWindows) {
        if (window.isVisible)
            return NSApplicationOcclusionStateVisible;
    }
    return 0;
}
- (void)activate
{
    if (self.activationPolicy == NSApplicationActivationPolicyProhibited)
        return;
    // Activation can unhide an application; keep that transition observable to
    // delegates instead of silently clearing _hidden below.
    if (self.isHidden)
        [self unhide:nil];
    // SetFrontProcess is exposed by some SkyLight builds, while LaunchServices
    // provides the public fallback. Failure leaves local activation unchanged:
    // a headless host still needs deterministic delegate semantics.
    typedef int (*SetFrontProcessFunction)(const void *);
    SetFrontProcessFunction setFront = (SetFrontProcessFunction)dlsym(
        RTLD_DEFAULT, "SLSSetFrontProcess");
    if (setFront != NULL) {
        struct { unsigned int high; unsigned int low; } process = {
            0, (unsigned int)getpid()
        };
        (void)setFront(&process);
    } else {
        typedef int (*SetFrontFunction)(const void *);
        SetFrontFunction publicSetFront =
            (SetFrontFunction)dlsym(RTLD_DEFAULT, "SetFrontProcess");
        if (publicSetFront != NULL) {
            struct { unsigned int high; unsigned int low; } process = {
                0, (unsigned int)getpid()
            };
            (void)publicSetFront(&process);
        }
    }
    id delegate;
    @synchronized (self) {
        if (_appFlags._active)
            return;
        _appFlags._active = 1;
        _appFlags._hidden = 0;
        delegate = _delegate;
    }
    SEL willCallback = @selector(applicationWillBecomeActive:);
    if ([delegate respondsToSelector:willCallback])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, willCallback, self);
    SEL callback = @selector(applicationDidBecomeActive:);
    if ([delegate respondsToSelector:callback])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, callback, self);
}
- (void)activateIgnoringOtherApps:(BOOL)ignoreOtherApps
{
    (void)ignoreOtherApps;
    // TODO: Cross-process activation policy is owned by the host session
    // manager; local AppKit activation remains useful without that service.
    [self activate];
}
- (void)deactivate
{
    id delegate;
    @synchronized (self) {
        if (!_appFlags._active)
            return;
        _appFlags._active = 0;
        delegate = _delegate;
    }
    SEL willCallback = @selector(applicationWillResignActive:);
    if ([delegate respondsToSelector:willCallback])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, willCallback, self);
    SEL callback = @selector(applicationDidResignActive:);
    if ([delegate respondsToSelector:callback])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, callback, self);
}
- (void)hide:(id)sender
{
    (void)sender;
    id delegate;
    @synchronized (self) {
        if (_appFlags._hidden || _appFlags._doingHide || _appFlags._doingUnhide)
            return;
        _appFlags._doingHide = YES;
        _appFlags._hidden = 1;
        delegate = _delegate;
    }
    @try {
        [self deactivate];
        NSMutableArray *hiddenWindows = [[NSMutableArray alloc] init];
        for (NSWindow *window in self.orderedWindows) {
            if (window.isVisible) {
                [hiddenWindows addObject:window];
                [window orderOut:nil];
            }
        }
        objc_setAssociatedObject(self, &PearsApplicationHiddenWindowsKey,
            hiddenWindows, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        SEL callback = @selector(applicationDidHide:);
        if ([delegate respondsToSelector:callback])
            ((void (*)(id, SEL, id))objc_msgSend)(delegate, callback, self);
    } @finally {
        @synchronized (self) {
            _appFlags._doingHide = NO;
        }
    }
}
- (void)unhide:(id)sender
{
    (void)sender;
    id delegate;
    @synchronized (self) {
        if (!_appFlags._hidden || _appFlags._doingHide || _appFlags._doingUnhide)
            return;
        _appFlags._doingUnhide = YES;
        _appFlags._hidden = 0;
        delegate = _delegate;
    }
    @try {
        NSArray *hiddenWindows = objc_getAssociatedObject(self,
            &PearsApplicationHiddenWindowsKey);
        objc_setAssociatedObject(self, &PearsApplicationHiddenWindowsKey, nil,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        for (NSWindow *window in [hiddenWindows reverseObjectEnumerator])
            if (!window.isVisible)
                [window orderFront:nil];
        SEL callback = @selector(applicationDidUnhide:);
        if ([delegate respondsToSelector:callback])
            ((void (*)(id, SEL, id))objc_msgSend)(delegate, callback, self);
    } @finally {
        @synchronized (self) {
            _appFlags._doingUnhide = NO;
        }
    }
}
- (NSWindow *)modalWindow
{
    @synchronized (self) {
        PearsApplicationModalState *state =
            [PearsApplicationModalStack(self, NO) lastObject];
        return state.window;
    }
}

- (void)pearsWindowDidBecomeKey:(NSWindow *)window
{
    if (window == nil)
        return;
    NSWindow *previous;
    @synchronized (self) {
        if (_keyWindow == window)
            return;
        previous = _keyWindow;
        if (previous != nil)
            [previous pearsSetKeyWindowFlag:NO];
        _previousKeyWindowX = previous;
        _keyWindow = window;
        [window pearsSetKeyWindowFlag:YES];
    }
    NSMutableArray *ordered = [self pearsMutableOrderedWindows];
    @synchronized (self) {
        [ordered removeObject:window];
        [ordered insertObject:window atIndex:0];
    }
    if (previous != nil)
        PearsApplicationNotifyWindow(previous, @selector(windowDidResignKey:),
                                     NSWindowDidResignKeyNotification);
    PearsApplicationNotifyWindow(window, @selector(windowDidBecomeKey:),
                                 NSWindowDidBecomeKeyNotification);
}

- (void)pearsWindowDidResignKey:(NSWindow *)window
{
    @synchronized (self) {
        if (_keyWindow != window)
            return;
        [window pearsSetKeyWindowFlag:NO];
        _keyWindow = nil;
    }
    PearsApplicationNotifyWindow(window, @selector(windowDidResignKey:),
                                 NSWindowDidResignKeyNotification);

    NSWindow *previous = _previousKeyWindowX;
    if (previous != nil && previous != window && previous.isVisible &&
        [previous canBecomeKeyWindow]) {
        @synchronized (self) {
            if (_previousKeyWindowX == previous)
                _previousKeyWindowX = nil;
        }
        [previous makeKeyWindow];
    }
}

- (void)pearsWindowDidResignKeyExternally:(NSWindow *)window
{
    @synchronized (self) {
        if (window == nil || _keyWindow != window)
            return;
        [window pearsSetKeyWindowFlag:NO];
        _keyWindow = nil;
        // Keep main-window status: losing server focus does not hide the window.
        _previousKeyWindowX = nil;
    }
    PearsApplicationNotifyWindow(window, @selector(windowDidResignKey:),
                                 NSWindowDidResignKeyNotification);
}

- (void)pearsWindowDidBecomeMain:(NSWindow *)window
{
    if (window == nil)
        return;
    @synchronized (self) {
        if (_mainWindow == window)
            return;
        [_mainWindow pearsSetMainWindowFlag:NO];
        _mainWindow = window;
        [window pearsSetMainWindowFlag:YES];
    }
    PearsApplicationNotifyWindow(window, @selector(windowDidBecomeMain:),
                                 NSWindowDidBecomeMainNotification);
}

- (void)pearsWindowDidResignMain:(NSWindow *)window
{
    @synchronized (self) {
        if (_mainWindow != window)
            return;
        [window pearsSetMainWindowFlag:NO];
        _mainWindow = nil;
    }
    PearsApplicationNotifyWindow(window, @selector(windowDidResignMain:),
                                 NSWindowDidResignMainNotification);
}

- (void)pearsWindowDidClose:(NSWindow *)window
{
    @synchronized (self) {
        [[self pearsMutableOrderedWindows] removeObject:window];
        if (_previousKeyWindowX == window)
            _previousKeyWindowX = nil;
    }
    [self pearsWindowDidResignKey:window];
    [self pearsWindowDidResignMain:window];

    BOOL cancelledModal = NO;
    @synchronized (self) {
        for (PearsApplicationModalState *state in
             PearsApplicationModalStack(self, NO)) {
            if (state.window != window || state.finished)
                continue;
            state.returnCode = NSRunAbortedResponse;
            state.finished = YES;
            cancelledModal = YES;
            break;
        }
    }
    if (cancelledModal) {
        NSCondition *condition = PearsApplicationEventCondition(self, NO);
        if (condition != nil) {
            [condition lock];
            [condition broadcast];
            [condition unlock];
        }
    }
}
- (void)run
{
    @synchronized (self) {
        if (_running)
            return;
        _running = YES;
    }
    [self finishLaunching];
    for (;;) {
        @synchronized (self) {
            if (!_running)
                break;
        }
        @autoreleasepool {
            NSDate *pollDeadline = [NSDate dateWithTimeIntervalSinceNow:0.01];
            NSEvent *event = [self nextEventMatchingMask:NSEventMaskAny
                untilDate:pollDeadline inMode:NSDefaultRunLoopMode dequeue:YES];
            if (event != nil)
                [self sendEvent:event];
        }
    }
}
- (void)finishLaunching
{
    id delegate;
    @synchronized (self) {
        if (_appFlags._finishedLaunching)
            return;
        // Mark before dispatch so a delegate that re-enters finishLaunching
        // cannot receive the launch-complete callback twice.
        _appFlags._finishedLaunching = YES;
        delegate = _delegate;
    }
    SEL callback = @selector(applicationDidFinishLaunching:);
    if ([delegate respondsToSelector:callback])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, callback, self);
}
- (BOOL)isRunning
{
    @synchronized (self) { return _running; }
}
- (void)terminate:(id)sender
{
    (void)sender;
    id delegate;
    @synchronized (self) {
        if (_appFlags._inTerminate || _appFlags._waitingForTerminationReply ||
            _appFlags._inTerminatePastPointOfNoReturn)
            return;
        // Modal loops must remain responsive until their owner completes. Keep
        // termination pending and start the delegate handshake after the outer
        // modal session has restored its key window.
        if (PearsApplicationModalStack(self, NO).count != 0) {
            objc_setAssociatedObject(self, &PearsApplicationTerminationPendingKey,
                                     @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            return;
        }
        _appFlags._inTerminate = YES;
        objc_setAssociatedObject(self, &PearsApplicationTerminationPendingKey,
                                 @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        delegate = _delegate;
    }

    SEL shouldTerminate = @selector(applicationShouldTerminate:);
    if (![delegate respondsToSelector:shouldTerminate]) {
        [self replyToApplicationShouldTerminate:YES];
        return;
    }

    NSInteger (*invoke)(id, SEL, id) = (NSInteger (*)(id, SEL, id))objc_msgSend;
    NSInteger response = invoke(delegate, shouldTerminate, self);
    if (response == 1) {
        [self replyToApplicationShouldTerminate:YES];
    } else if (response == 0) {
        [self replyToApplicationShouldTerminate:NO];
    } else if (response == 2) {
        @synchronized (self) {
            // A delegate may answer synchronously while returning the async
            // result. Do not resurrect the waiting state after that reply has
            // already completed the termination handshake.
            NSNumber *pending = objc_getAssociatedObject(
                self, &PearsApplicationTerminationPendingKey);
            if (_appFlags._inTerminate && pending != nil)
                _appFlags._waitingForTerminationReply = YES;
        }
    } else {
        [self replyToApplicationShouldTerminate:NO];
    }
}
- (void)hideOtherApplications:(id)sender
{
    (void)sender;
    typedef uint32_t (*NotifyRegisterCheck)(const char *, int *);
    typedef uint32_t (*NotifySetState)(int, uint64_t);
    typedef uint32_t (*NotifyPost)(const char *);
    typedef uint32_t (*NotifyCancel)(int);
    NotifyRegisterCheck registerCheck = (NotifyRegisterCheck)dlsym(
        RTLD_DEFAULT, "notify_register_check");
    NotifySetState setState = (NotifySetState)dlsym(RTLD_DEFAULT, "notify_set_state");
    NotifyPost post = (NotifyPost)dlsym(RTLD_DEFAULT, "notify_post");
    NotifyCancel cancel = (NotifyCancel)dlsym(RTLD_DEFAULT, "notify_cancel");
    if (registerCheck == NULL || setState == NULL || post == NULL || cancel == NULL)
        return;
    int token = 0;
    const char *name = "org.puredarwin.appkit.hide-others";
    if (registerCheck(name, &token) != 0)
        return;
    (void)setState(token, (uint64_t)getpid());
    (void)post(name);
    (void)cancel(token);
}
- (void)replyToApplicationShouldTerminate:(BOOL)shouldTerminate
{
    id delegate = nil;
    @synchronized (self) {
        NSNumber *pending = objc_getAssociatedObject(
            self, &PearsApplicationTerminationPendingKey);
        if (!_appFlags._inTerminate || pending == nil)
            return;
        objc_setAssociatedObject(self, &PearsApplicationTerminationPendingKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        _appFlags._waitingForTerminationReply = NO;
        _appFlags._inTerminate = NO;
        if (shouldTerminate) {
            _appFlags._inTerminatePastPointOfNoReturn = YES;
            delegate = _delegate;
            _running = NO;
        }
    }
    if (shouldTerminate) {
        // Close a stable back-to-front snapshot: close callbacks may reorder,
        // remove, or add windows, and must not invalidate this traversal.
        NSArray *windows = self.orderedWindows;
        for (NSWindow *window in [windows reverseObjectEnumerator])
            [window close];
        // A window's close callback may replace the application delegate.
        // Resolve it after closing so the termination callback goes to the
        // delegate that owns the final application state.
        @synchronized (self) {
            delegate = _delegate;
        }
        SEL callback = @selector(applicationWillTerminate:);
        if ([delegate respondsToSelector:callback])
            ((void (*)(id, SEL, id))objc_msgSend)(delegate, callback, self);
        [[NSNotificationCenter defaultCenter]
            postNotificationName:NSApplicationWillTerminateNotification object:self];
        [[NSNotificationCenter defaultCenter]
            postNotificationName:NSApplicationDidTerminateNotification object:self];
        NSCondition *condition = PearsApplicationEventCondition(self, NO);
        if (condition != nil) {
            [condition lock];
            [condition broadcast];
            [condition unlock];
        }
    }
}
- (NSEvent *)nextEventMatchingMask:(NSEventMask)mask untilDate:(NSDate *)expiration
                            inMode:(NSString *)mode dequeue:(BOOL)dequeue
{
    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    NSString *runLoopMode = mode ?: NSDefaultRunLoopMode;
    for (;;) {
        NSCondition *condition = PearsApplicationEventCondition(self, YES);
        [condition lock];
        {
            NSMutableArray *queue = PearsApplicationEventQueue(self, NO);
            for (NSUInteger index = 0; index < queue.count; index++) {
                NSEvent *event = [queue objectAtIndex:index];
                if (!PearsEventMatchesMask(event, mask))
                    continue;
                if (dequeue)
                    [queue removeObjectAtIndex:index];
                [condition unlock];
                return event;
            }
            if (expiration != nil && expiration.timeIntervalSinceNow <= 0.0) {
                [condition unlock];
                return nil;
            }
            NSDate *wakeDate = [NSDate dateWithTimeIntervalSinceNow:0.01];
            if (expiration != nil && expiration.timeIntervalSinceNow < 0.01)
                wakeDate = expiration;
            (void)[condition waitUntilDate:wakeDate];
        }
        [condition unlock];

        int result = pears_window_poll_event();
        if (result < 0)
            return nil;
        if (result > 0)
            continue;

        (void)[runLoop runMode:runLoopMode
                     beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    }
}

- (void)postEvent:(NSEvent *)event atStart:(BOOL)atStart
{
    if (event == nil)
        return;
    NSCondition *condition = PearsApplicationEventCondition(self, YES);
    [condition lock];
    {
        NSMutableArray *queue = PearsApplicationEventQueue(self, YES);
        if (atStart)
            [queue insertObject:event atIndex:0];
        else
            [queue addObject:event];
        [condition signal];
    }
    [condition unlock];
}

- (void)pearsQueueEvent:(NSEvent *)event forWindow:(NSWindow *)window
{
    if (event == nil || window == nil)
        return;
    [event pearsSetWindow:window];
    NSCondition *condition = PearsApplicationEventCondition(self, YES);
    [condition lock];
    {
        [PearsApplicationEventWindows(self, YES) setObject:window forKey:event];
        [PearsApplicationEventQueue(self, YES) addObject:event];
        [condition signal];
    }
    [condition unlock];
}

- (void)sendEvent:(NSEvent *)event
{
    if (event == nil)
        return;
    NSWindow *window = nil;
    NSCondition *condition = PearsApplicationEventCondition(self, YES);
    [condition lock];
    {
        NSMapTable *windows = PearsApplicationEventWindows(self, NO);
        window = [windows objectForKey:event];
        [windows removeObjectForKey:event];
    }
    [condition unlock];
    if (window == nil)
        window = event.window;
    NSWindow *activeSheet = PearsActiveSheetWindow(self);
    BOOL keyboardEvent = event.type == NSEventTypeKeyDown ||
        event.type == NSEventTypeKeyUp || event.type == NSEventTypeFlagsChanged;
    if (keyboardEvent) {
        NSWindow *keyWindow = activeSheet ?: self.keyWindow;
        // A queued event can retain the window that produced it. Once the
        // application has no key window, that stale association must not
        // revive keyboard input into a window that has already resigned.
        if (keyWindow == nil)
            return;
        window = keyWindow;
    }
    if (activeSheet != nil && window != activeSheet)
        return;
    NSWindow *modal = self.modalWindow;
    if (modal != nil && window != modal)
        return;
    NSEvent *previousEvent;
    @synchronized (self) {
        previousEvent = _currentEvent;
        _currentEvent = event;
    }
    @try {
        BOOL handled = NO;
        if (keyboardEvent && event.type == NSEventTypeKeyDown &&
            activeSheet == nil && self.modalWindow == nil) {
            [self.mainMenu update];
            [self updateWindowsItem];
            handled = [self.mainMenu performKeyEquivalent:event];
        }
        if (!handled && event.type == NSEventTypeKeyDown)
            handled = PearsApplicationPerformResponderKeyEquivalent(window, event);
        if (!handled)
            [window sendEvent:event];
    } @finally {
        @synchronized (self) {
            _currentEvent = previousEvent;
        }
    }
}
- (NSInteger)runModalForWindow:(NSWindow *)window
{
    if (window == nil)
        return 0;
    NSModalSession session = [self beginModalSessionForWindow:window];
    if (session == NULL)
        return NSRunAbortedResponse;
    NSInteger response;
    do {
        @autoreleasepool { response = [self runModalSession:session]; }
    } while (response == NSRunContinuesResponse);
    [self endModalSession:session];
    return response;
}
- (void)stopModal
{
    [self stopModalWithCode:NSRunStoppedResponse];
}
- (void)stopModalWithCode:(NSInteger)returnCode
{
    @synchronized (self) {
        PearsApplicationModalState *state = PearsApplicationModalStack(self, NO).lastObject;
        if (state == nil || state.finished)
            return;
        state.returnCode = returnCode;
        state.finished = YES;
    }
    NSCondition *condition = PearsApplicationEventCondition(self, NO);
    if (condition != nil) {
        [condition lock];
        [condition broadcast];
        [condition unlock];
    }
}
- (void)abortModal
{
    [self stopModalWithCode:NSRunAbortedResponse];
}
- (NSModalSession)beginModalSessionForWindow:(NSWindow *)window
{
    if (window == nil)
        return NULL;
    // Each modal depth must own a distinct window. Reopening a window already
    // in the stack would make modalWindow ambiguous and can strand its parent.
    @synchronized (self) {
        if (PearsApplicationHasModalWindow(self, window))
            return NULL;
    }
    NSModalSession session = calloc(1, sizeof(*session));
    if (session == NULL)
        return NULL;
    static unsigned long long nextGeneration = 1;
    @synchronized ([NSApplication class]) {
        session->x5 = (long long)nextGeneration++;
    }

    PearsApplicationModalState *state = [[PearsApplicationModalState alloc] init];
    state.window = window;
    state.previousKeyWindow = self.keyWindow;
    state.sessionGeneration = (unsigned long long)session->x5;
    state.returnCode = NSRunContinuesResponse;
    NSMutableArray *stack = PearsApplicationModalStack(self, YES);
    NSMutableDictionary *sessions = PearsApplicationModalSessions(self, YES);
    @synchronized (self) {
        if (PearsApplicationHasModalWindow(self, window)) {
            free(session);
            return NULL;
        }
        [stack addObject:state];
        sessions[PearsModalSessionKey(session)] = state;
    }
    if (!window.isVisible)
        [window makeKeyAndOrderFront:nil];
    else
        [window makeKeyWindow];
    return session;
}
- (NSInteger)runModalSession:(NSModalSession)session
{
    if (session == NULL)
        return NSRunAbortedResponse;
    PearsApplicationModalState *state;
    NSMutableDictionary *sessions = PearsApplicationModalSessions(self, NO);
    @synchronized (self) {
        state = sessions[PearsModalSessionKey(session)];
    }
    if (state == nil)
        return NSRunAbortedResponse;
    if (state.sessionGeneration != (unsigned long long)session->x5)
        return NSRunAbortedResponse;
    BOOL finished;
    NSInteger response = PearsModalSessionResponse(self, state, &finished);
    @synchronized (self) {
        // A nested modal owns event pumping until it ends. An outer session
        // remains live but must not consume events aimed at the inner window.
        if (PearsApplicationModalStack(self, NO).lastObject != state)
            return NSRunContinuesResponse;
    }
    if (finished)
        return response;

    NSEvent *event = [self nextEventMatchingMask:NSEventMaskAny
        untilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]
        inMode:NSDefaultRunLoopMode dequeue:YES];
    if (event != nil)
        [self sendEvent:event];
    response = PearsModalSessionResponse(self, state, &finished);
    return finished ? response : NSRunContinuesResponse;
}
- (void)endModalSession:(NSModalSession)session
{
    if (session == NULL)
        return;
    NSValue *key = PearsModalSessionKey(session);
    PearsApplicationModalState *state;
    NSMutableArray *stack = PearsApplicationModalStack(self, NO);
    NSMutableDictionary *sessions = PearsApplicationModalSessions(self, NO);
    @synchronized (self) {
        state = sessions[key];
        if (state == nil || stack.lastObject != state)
            return;
        [sessions removeObjectForKey:key];
        [stack removeLastObject];
    }
    free(session);
    NSWindow *previous = state.previousKeyWindow;
    if (previous != nil && previous.isVisible && [previous canBecomeKeyWindow])
        [previous makeKeyWindow];
    BOOL terminateWhenModalEnds = NO;
    @synchronized (self) {
        terminateWhenModalEnds = stack.count == 0 &&
            [objc_getAssociatedObject(self, &PearsApplicationTerminationPendingKey)
                boolValue] && !_appFlags._inTerminate;
        if (terminateWhenModalEnds)
            objc_setAssociatedObject(self, &PearsApplicationTerminationPendingKey, nil,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (terminateWhenModalEnds)
        [self terminate:nil];
}
- (void)stop:(id)sender
{
    (void)sender;
    [self stopModalWithCode:-1000];
    @synchronized (self) { _running = NO; }
    NSCondition *condition = PearsApplicationEventCondition(self, NO);
    if (condition != nil) {
        [condition lock];
        [condition broadcast];
        [condition unlock];
    }
}
@end
