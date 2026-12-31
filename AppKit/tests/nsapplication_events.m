// SPDX-License-Identifier: MIT
// Cross-link the queued NSEvent ordering, masking, peeking, and deadline API.
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSNotification.h>
#import <AppKit/NSDesktopConstants.h>
#include <stdint.h>

@interface NSEvent (PearsQueueFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (void)pearsSetWindow:(NSWindow *)window;
@end
@interface NSApplication (PearsQueueFixture)
- (void)pearsQueueEvent:(NSEvent *)event forWindow:(NSWindow *)window;
- (void)pearsWindowDidBecomeKey:(NSWindow *)window;
- (void)pearsWindowDidResignKey:(NSWindow *)window;
- (void)pearsWindowDidResignKeyExternally:(NSWindow *)window;
- (NSInteger)runModalForWindow:(NSWindow *)window;
- (NSModalSession)beginModalSessionForWindow:(NSWindow *)window;
- (NSInteger)runModalSession:(NSModalSession)session;
- (void)endModalSession:(NSModalSession)session;
- (void)stopModalWithCode:(NSInteger)code;
- (void)stopModal;
- (void)abortModal;
- (void)pearsWindowDidClose:(NSWindow *)window;
@end

@interface NSApplication (PearsOrderedWindowsFixture)
@property (nonatomic, readonly, copy) NSArray *orderedWindows;
- (NSArray *)makeWindowsPerform:(SEL)selector inOrder:(BOOL)order;
@end

@interface NSApplication (PearsLaunchFixture)
- (void)setDelegate:(id)delegate;
@end

@interface LaunchDelegateProbe : NSObject
@property (nonatomic, weak) NSApplication *application;
@property (nonatomic) NSInteger launchCount;
@property (nonatomic) NSInteger becameActiveCount;
@property (nonatomic) NSInteger resignedActiveCount;
@property (nonatomic) NSInteger willBecomeActiveCount;
@property (nonatomic) NSInteger willResignActiveCount;
@property (nonatomic) NSInteger hiddenCount;
@property (nonatomic) NSInteger unhiddenCount;
- (void)applicationDidFinishLaunching:(NSApplication *)application;
- (void)applicationDidBecomeActive:(NSApplication *)application;
- (void)applicationDidResignActive:(NSApplication *)application;
- (void)applicationWillBecomeActive:(NSApplication *)application;
- (void)applicationWillResignActive:(NSApplication *)application;
- (void)applicationDidHide:(NSApplication *)application;
- (void)applicationDidUnhide:(NSApplication *)application;
@end
@implementation LaunchDelegateProbe
- (void)applicationDidFinishLaunching:(NSApplication *)application
{
    if (application != self.application)
        return;
    self.launchCount++;
    // Reentrant completion must not dispatch the callback again.
    [application finishLaunching];
}
- (void)applicationDidBecomeActive:(NSApplication *)application
{
    if (application == self.application)
        self.becameActiveCount++;
}
- (void)applicationDidResignActive:(NSApplication *)application
{
    if (application == self.application)
        self.resignedActiveCount++;
}
- (void)applicationWillBecomeActive:(NSApplication *)application
{
    if (application == self.application)
        self.willBecomeActiveCount++;
}
- (void)applicationWillResignActive:(NSApplication *)application
{
    if (application == self.application)
        self.willResignActiveCount++;
}
- (void)applicationDidHide:(NSApplication *)application
{
    if (application == self.application)
        self.hiddenCount++;
}
- (void)applicationDidUnhide:(NSApplication *)application
{
    if (application == self.application)
        self.unhiddenCount++;
}
@end

@interface KeyWindowProbe : NSObject
@property (nonatomic, weak) NSApplication *application;
@property (nonatomic, weak) id delegate;
@property (nonatomic) BOOL key;
@property (nonatomic) BOOL visible;
@property (nonatomic) BOOL sheet;
@property (nonatomic, weak) NSWindow *attachedSheet;
@property (nonatomic) NSInteger deliveredEventCount;
@property (nonatomic) NSEventType lastDeliveredEventType;
@property (nonatomic) BOOL observedCurrentEvent;
@property (nonatomic) BOOL handlesKeyEquivalent;
@property (nonatomic) NSInteger keyEquivalentCount;
- (id)firstResponder;
- (id)nextResponder;
- (BOOL)performKeyEquivalent:(NSEvent *)event;
- (id)windowProbeResult;
- (BOOL)isVisible;
- (BOOL)isSheet;
- (BOOL)canBecomeKeyWindow;
- (void)pearsSetKeyWindowFlag:(BOOL)key;
- (void)makeKeyWindow;
- (void)sendEvent:(NSEvent *)event;
- (id)delegate;
@end

@implementation KeyWindowProbe
@synthesize delegate = _delegate;
- (void)pearsSetKeyWindowFlag:(BOOL)key { self.key = key; }
- (id)delegate { return _delegate; }
- (BOOL)isVisible { return self.visible; }
- (BOOL)isSheet { return self.sheet; }
- (BOOL)canBecomeKeyWindow { return YES; }
- (id)windowProbeResult { return self.key ? self : nil; }
- (id)firstResponder { return self; }
- (id)nextResponder { return nil; }
- (BOOL)performKeyEquivalent:(NSEvent *)event
{
    if (event.type != NSEventTypeKeyDown)
        return NO;
    self.keyEquivalentCount++;
    return self.handlesKeyEquivalent;
}
- (void)makeKeyWindow
{
    [self.application pearsWindowDidBecomeKey:(NSWindow *)self];
}
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (void)sendEvent:(NSEvent *)event
{
    self.observedCurrentEvent = self.application.currentEvent == event;
    self.lastDeliveredEventType = event.type;
    self.deliveredEventCount++;
}
@end

@interface WindowLifecycleDelegateProbe : NSObject
@property (nonatomic) NSInteger didBecomeKeyCount;
@property (nonatomic) NSInteger didResignKeyCount;
- (void)windowDidBecomeKey:(NSNotification *)notification;
- (void)windowDidResignKey:(NSNotification *)notification;
@end
@implementation WindowLifecycleDelegateProbe
- (void)windowDidBecomeKey:(NSNotification *)notification
{
    if ([notification.name isEqualToString:NSWindowDidBecomeKeyNotification] &&
        notification.object != nil)
        self.didBecomeKeyCount++;
}
- (void)windowDidResignKey:(NSNotification *)notification
{
    if ([notification.name isEqualToString:NSWindowDidResignKeyNotification] &&
        notification.object != nil)
        self.didResignKeyCount++;
}
@end

@interface WindowLifecycleNotificationProbe : NSObject
@property (nonatomic) NSInteger count;
@property (nonatomic, weak) WindowLifecycleDelegateProbe *delegate;
@property (nonatomic) BOOL callbacksPrecededNotifications;
- (void)receivedWindowNotification:(NSNotification *)notification;
@end
@implementation WindowLifecycleNotificationProbe
- (void)receivedWindowNotification:(NSNotification *)notification
{
    if ([notification.name isEqualToString:NSWindowDidBecomeKeyNotification]) {
        self.callbacksPrecededNotifications =
            self.callbacksPrecededNotifications || self.delegate.didBecomeKeyCount > 0;
        self.count++;
    } else if ([notification.name isEqualToString:NSWindowDidResignKeyNotification]) {
        self.callbacksPrecededNotifications =
            self.callbacksPrecededNotifications || self.delegate.didResignKeyCount > 0;
        self.count++;
    }
}
@end

@interface ModalWindowProbe : NSObject
@property (nonatomic, weak) NSApplication *application;
@property (nonatomic) BOOL visible;
@property (nonatomic) BOOL key;
@property (nonatomic, weak) NSWindow *attachedSheet;
@property (nonatomic) NSInteger deliveredEventCount;
@property (nonatomic) BOOL stopWithoutCode;
@property (nonatomic) BOOL abortInstead;
@property (nonatomic) BOOL observedCurrentEvent;
- (BOOL)isVisible;
- (BOOL)isSheet;
- (BOOL)canBecomeKeyWindow;
- (void)pearsSetKeyWindowFlag:(BOOL)key;
- (void)pearsWindowDidBecomeKey:(NSWindow *)window;
- (void)makeKeyAndOrderFront:(id)sender;
- (void)makeKeyWindow;
- (void)sendEvent:(NSEvent *)event;
@end
@implementation ModalWindowProbe
- (BOOL)isVisible { return self.visible; }
- (BOOL)isSheet { return NO; }
- (BOOL)canBecomeKeyWindow { return YES; }
- (void)pearsSetKeyWindowFlag:(BOOL)key { self.key = key; }
- (void)pearsWindowDidBecomeKey:(NSWindow *)window
{
    [self.application pearsWindowDidBecomeKey:window];
}
- (void)makeKeyAndOrderFront:(id)sender
{
    (void)sender;
    self.visible = YES;
    [self.application pearsWindowDidBecomeKey:(NSWindow *)self];
}
- (void)makeKeyWindow
{
    [self.application pearsWindowDidBecomeKey:(NSWindow *)self];
}
- (void)sendEvent:(NSEvent *)event
{
    self.observedCurrentEvent = self.application.currentEvent == event;
    if (self.application.modalWindow != (NSWindow *)self)
        return;
    self.deliveredEventCount++;
    if (self.abortInstead)
        [self.application abortModal];
    else if (self.stopWithoutCode)
        [self.application stopModal];
    else
        [self.application stopModalWithCode:42];
}
@end

@interface NestedEventProbe : NSObject
@property (nonatomic, weak) NSApplication *application;
@property (nonatomic, strong) NSEvent *nestedEvent;
@property (nonatomic) BOOL restoredOuterEvent;
- (void)sendEvent:(NSEvent *)event;
@end
@implementation NestedEventProbe
- (void)sendEvent:(NSEvent *)event
{
    if (self.application.currentEvent != event)
        return;
    [self.application sendEvent:self.nestedEvent];
    self.restoredOuterEvent = self.application.currentEvent == event;
}
@end

@interface ModalTerminationProbe : NSObject
@property (nonatomic) NSInteger requestCount;
- (NSInteger)applicationShouldTerminate:(NSApplication *)application;
@end
@implementation ModalTerminationProbe
- (NSInteger)applicationShouldTerminate:(NSApplication *)application
{
    (void)application;
    self.requestCount++;
    return 0;
}
@end

static NSEventMask maskFor(NSEventType type)
{
    return 1ULL << (NSUInteger)type;
}

int main(void)
{
    NSApplication *application = [[NSApplication alloc] init];
    LaunchDelegateProbe *launchDelegate = [[LaunchDelegateProbe alloc] init];
    launchDelegate.application = application;
    [application setDelegate:launchDelegate];
    [application finishLaunching];
    [application finishLaunching];
    if (launchDelegate.launchCount != 1)
        return 33;
    if (application.activationPolicy != NSApplicationActivationPolicyRegular ||
        ![application setActivationPolicy:NSApplicationActivationPolicyAccessory] ||
        application.activationPolicy != NSApplicationActivationPolicyAccessory ||
        [application setActivationPolicy:(NSApplicationActivationPolicy)3])
        return 34;
    [application activate];
    [application activate];
    if (!application.isActive || launchDelegate.becameActiveCount != 1 ||
        launchDelegate.willBecomeActiveCount != 1)
        return 35;
    [application hide:nil];
    [application hide:nil];
    if (!application.isHidden || application.isActive ||
        launchDelegate.hiddenCount != 1 || launchDelegate.resignedActiveCount != 1 ||
        launchDelegate.willResignActiveCount != 1)
        return 36;
    [application unhide:nil];
    [application unhide:nil];
    if (application.isHidden || launchDelegate.unhiddenCount != 1)
        return 37;
    [application activate];
    [application deactivate];
    if (application.isActive || launchDelegate.becameActiveCount != 2 ||
        launchDelegate.resignedActiveCount != 2 ||
        launchDelegate.willBecomeActiveCount != 2 ||
        launchDelegate.willResignActiveCount != 2)
        return 38;
    if (![application setActivationPolicy:NSApplicationActivationPolicyProhibited] ||
        application.isActive)
        return 39;
    [application activate];
    if (application.isActive ||
        ![application setActivationPolicy:NSApplicationActivationPolicyRegular])
        return 40;
    if (application.presentationOptions != NSApplicationPresentationDefault)
        return 44;
    application.presentationOptions = NSApplicationPresentationHideDock |
        NSApplicationPresentationHideMenuBar |
        NSApplicationPresentationDisableForceQuit;
    if (application.presentationOptions != (NSApplicationPresentationHideDock |
        NSApplicationPresentationHideMenuBar |
        NSApplicationPresentationDisableForceQuit))
        return 45;
    application.presentationOptions = NSApplicationPresentationAutoHideDock |
        NSApplicationPresentationAutoHideMenuBar;
    if (application.presentationOptions != (NSApplicationPresentationAutoHideDock |
        NSApplicationPresentationAutoHideMenuBar))
        return 46;
    application.presentationOptions = NSApplicationPresentationAutoHideDock |
        NSApplicationPresentationHideDock;
    if (application.presentationOptions != (NSApplicationPresentationAutoHideDock |
        NSApplicationPresentationAutoHideMenuBar))
        return 47;
    application.presentationOptions = NSApplicationPresentationDisableProcessSwitching;
    if (application.presentationOptions != (NSApplicationPresentationAutoHideDock |
        NSApplicationPresentationAutoHideMenuBar))
        return 48;
    NSEvent *key = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:7];
    NSEvent *scroll = [[NSEvent alloc] initPearsWithType:NSEventTypeScrollWheel keyCode:0];
    [application postEvent:key atStart:NO];
    [application postEvent:scroll atStart:YES];

    if ([application nextEventMatchingMask:NSEventMaskAny untilDate:nil
                                    inMode:@"PearsQueueFixture" dequeue:NO] != scroll)
        return 1;
    if ([application nextEventMatchingMask:maskFor(NSEventTypeKeyDown) untilDate:nil
                                    inMode:@"PearsQueueFixture" dequeue:NO] != key)
        return 2;
    if ([application nextEventMatchingMask:maskFor(NSEventTypeKeyDown) untilDate:nil
                                    inMode:@"PearsQueueFixture" dequeue:YES] != key)
        return 3;
    if ([application nextEventMatchingMask:NSEventMaskAny untilDate:nil
                                    inMode:@"PearsQueueFixture" dequeue:YES] != scroll)
        return 4;
    if ([application nextEventMatchingMask:NSEventMaskAny
                                 untilDate:[NSDate dateWithTimeIntervalSinceNow:-1.0]
                                    inMode:@"PearsQueueFixture" dequeue:YES] != nil)
        return 5;
    NSObject *window = [[NSObject alloc] init];
    [application pearsQueueEvent:key forWindow:(NSWindow *)window];
    if (key.window != window)
        return 6;

    KeyWindowProbe *first = [[KeyWindowProbe alloc] init];
    KeyWindowProbe *second = [[KeyWindowProbe alloc] init];
    first.application = application;
    second.application = application;
    first.visible = YES;
    second.visible = YES;
    WindowLifecycleDelegateProbe *windowDelegate =
        [[WindowLifecycleDelegateProbe alloc] init];
    first.delegate = windowDelegate;
    WindowLifecycleNotificationProbe *notificationProbe =
        [[WindowLifecycleNotificationProbe alloc] init];
    notificationProbe.delegate = windowDelegate;
    NSNotificationCenter *notificationCenter = [NSNotificationCenter defaultCenter];
    [notificationCenter addObserver:notificationProbe
                           selector:@selector(receivedWindowNotification:)
                               name:NSWindowDidBecomeKeyNotification object:(NSWindow *)first];
    [notificationCenter addObserver:notificationProbe
                           selector:@selector(receivedWindowNotification:)
                               name:NSWindowDidResignKeyNotification object:(NSWindow *)first];
    [application pearsWindowDidBecomeKey:(NSWindow *)first];
    if (windowDelegate.didBecomeKeyCount != 1 || notificationProbe.count != 1 ||
        !notificationProbe.callbacksPrecededNotifications)
        return 53;
    [application pearsWindowDidBecomeKey:(NSWindow *)second];
    if (application.keyWindow != (NSWindow *)second || first.key || !second.key)
        return 7;
    NSArray *ordered = application.orderedWindows;
    if (ordered.count != 2 || ordered[0] != (NSWindow *)second ||
        ordered[1] != (NSWindow *)first)
        return 49;
    NSArray *performed = [application makeWindowsPerform:@selector(windowProbeResult)
                                                  inOrder:NO];
    if (performed.count != 1 || performed[0] != (NSWindow *)second)
        return 50;
    [application pearsWindowDidResignKey:(NSWindow *)second];
    if (application.keyWindow != (NSWindow *)first || !first.key || second.key)
        return 8;
    if (windowDelegate.didResignKeyCount != 1)
        return 54;
    [application pearsWindowDidResignKeyExternally:(NSWindow *)first];
    if (application.keyWindow != nil || first.key ||
        windowDelegate.didResignKeyCount != 2 || notificationProbe.count != 4 ||
        !notificationProbe.callbacksPrecededNotifications)
        return 55;
    [application pearsWindowDidBecomeKey:(NSWindow *)second];

    ModalWindowProbe *modalWindow = [[ModalWindowProbe alloc] init];
    modalWindow.application = application;
    NSEvent *modalEvent = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown keyCode:0];
    [application pearsQueueEvent:modalEvent forWindow:(NSWindow *)modalWindow];
    NSInteger modalResult = [application runModalForWindow:(NSWindow *)modalWindow];
    if (modalResult != 42 || application.modalWindow != nil ||
        modalWindow.deliveredEventCount != 1 || !modalWindow.observedCurrentEvent ||
        application.currentEvent != nil)
        return 9;
    if (application.keyWindow != (NSWindow *)first || !first.key || modalWindow.visible == NO)
        return 10;
    modalWindow.stopWithoutCode = YES;
    [application pearsQueueEvent:modalEvent forWindow:(NSWindow *)modalWindow];
    if ([application runModalForWindow:(NSWindow *)modalWindow] != NSRunStoppedResponse ||
        application.modalWindow != nil || modalWindow.deliveredEventCount != 2)
        return 11;

    modalWindow.stopWithoutCode = NO;
    [application pearsQueueEvent:modalEvent forWindow:(NSWindow *)modalWindow];
    NSModalSession session = [application beginModalSessionForWindow:(NSWindow *)modalWindow];
    if (session == NULL || application.modalWindow != (NSWindow *)modalWindow ||
        [application runModalSession:session] != 42)
        return 12;
    [application endModalSession:session];
    if (application.modalWindow != nil || application.keyWindow != (NSWindow *)first)
        return 13;
    if ([application runModalSession:session] != NSRunAbortedResponse)
        return 41;
    [application endModalSession:session];
    if (application.modalWindow != nil)
        return 42;
    if ([application runModalSession:(NSModalSession)(uintptr_t)1] !=
        NSRunAbortedResponse)
        return 43;

    modalWindow.stopWithoutCode = YES;
    session = [application beginModalSessionForWindow:(NSWindow *)modalWindow];
    if (session == NULL || [application runModalSession:session] != NSRunContinuesResponse)
        return 14;
    [application stopModal];
    NSInteger stoppedResult = [application runModalSession:session];
    [application endModalSession:session];
    if (stoppedResult != NSRunStoppedResponse || application.modalWindow != nil)
        return 15;

    modalWindow.stopWithoutCode = NO;
    modalWindow.abortInstead = YES;
    [application pearsQueueEvent:modalEvent forWindow:(NSWindow *)modalWindow];
    session = [application beginModalSessionForWindow:(NSWindow *)modalWindow];
    if (session == NULL)
        return 16;
    NSInteger abortedResult = [application runModalSession:session];
    [application endModalSession:session];
    if (abortedResult != NSRunAbortedResponse || application.modalWindow != nil)
        return 17;

    ModalWindowProbe *closedModal = [[ModalWindowProbe alloc] init];
    closedModal.application = application;
    NSModalSession closedSession =
        [application beginModalSessionForWindow:(NSWindow *)closedModal];
    if (closedSession == NULL ||
        [application runModalSession:closedSession] != NSRunContinuesResponse)
        return 30;
    [application pearsWindowDidClose:(NSWindow *)closedModal];
    if ([application runModalSession:closedSession] != NSRunAbortedResponse)
        return 31;
    [application endModalSession:closedSession];
    if (application.modalWindow != nil || application.keyWindow != (NSWindow *)first)
        return 32;

    ModalWindowProbe *outerModal = [[ModalWindowProbe alloc] init];
    ModalWindowProbe *innerModal = [[ModalWindowProbe alloc] init];
    outerModal.application = application;
    innerModal.application = application;
    innerModal.stopWithoutCode = YES;
    NSModalSession outerSession =
        [application beginModalSessionForWindow:(NSWindow *)outerModal];
    NSModalSession innerSession =
        [application beginModalSessionForWindow:(NSWindow *)innerModal];
    if (outerSession == NULL || innerSession == NULL ||
        application.modalWindow != (NSWindow *)innerModal ||
        [application beginModalSessionForWindow:(NSWindow *)innerModal] != NULL)
        return 23;
    NSEvent *outerQueuedEvent =
        [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown keyCode:0];
    [application pearsQueueEvent:outerQueuedEvent forWindow:(NSWindow *)outerModal];
    if ([application runModalSession:outerSession] != NSRunContinuesResponse ||
        [application nextEventMatchingMask:NSEventMaskAny untilDate:nil
                                    inMode:@"PearsQueueFixture" dequeue:NO] != outerQueuedEvent)
        return 24;
    [application endModalSession:outerSession];
    if (application.modalWindow != (NSWindow *)innerModal)
        return 25;
    [application stopModalWithCode:73];
    if ([application runModalSession:innerSession] != 73)
        return 26;
    [application endModalSession:innerSession];
    if (application.modalWindow != (NSWindow *)outerModal ||
        application.keyWindow != (NSWindow *)outerModal)
        return 27;
    if ([application runModalSession:outerSession] != 42)
        return 28;
    [application endModalSession:outerSession];
    if (application.modalWindow != nil || application.keyWindow != (NSWindow *)first)
        return 29;

    KeyWindowProbe *activeSheet = [[KeyWindowProbe alloc] init];
    activeSheet.application = application;
    activeSheet.visible = YES;
    activeSheet.sheet = YES;
    [application pearsWindowDidBecomeKey:(NSWindow *)activeSheet];
    NSEvent *blockedParentEvent =
        [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown keyCode:0];
    [application pearsQueueEvent:blockedParentEvent forWindow:(NSWindow *)first];
    [application sendEvent:blockedParentEvent];
    if (first.deliveredEventCount != 0 || activeSheet.deliveredEventCount != 0)
        return 18;
    NSEvent *sheetEvent = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown keyCode:0];
    [application pearsQueueEvent:sheetEvent forWindow:(NSWindow *)activeSheet];
    [application sendEvent:sheetEvent];
    if (application.currentEvent != nil)
        return 51;
    NSEvent *keyEvent = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:0];
    [application pearsQueueEvent:keyEvent forWindow:(NSWindow *)first];
    [application sendEvent:keyEvent];
    if (activeSheet.lastDeliveredEventType != NSEventTypeKeyDown)
        return 19;
    activeSheet.handlesKeyEquivalent = YES;
    NSEvent *equivalentEvent =
        [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:12];
    [application pearsQueueEvent:equivalentEvent forWindow:(NSWindow *)first];
    NSInteger deliveredBeforeEquivalent = activeSheet.deliveredEventCount;
    NSInteger equivalentsBefore = activeSheet.keyEquivalentCount;
    [application sendEvent:equivalentEvent];
    if (activeSheet.keyEquivalentCount != equivalentsBefore + 1 ||
        activeSheet.deliveredEventCount != deliveredBeforeEquivalent)
        return 56;
    activeSheet.handlesKeyEquivalent = NO;
    NSEvent *keyUpEvent = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyUp keyCode:0];
    [application pearsQueueEvent:keyUpEvent forWindow:(NSWindow *)first];
    [application sendEvent:keyUpEvent];
    if (activeSheet.lastDeliveredEventType != NSEventTypeKeyUp)
        return 20;
    NSEvent *flagsEvent = [[NSEvent alloc] initPearsWithType:NSEventTypeFlagsChanged keyCode:0];
    [application pearsQueueEvent:flagsEvent forWindow:(NSWindow *)first];
    [application sendEvent:flagsEvent];
    if (activeSheet.lastDeliveredEventType != NSEventTypeFlagsChanged)
        return 21;
    [application pearsWindowDidResignKey:(NSWindow *)activeSheet];
    if (activeSheet.deliveredEventCount != 4 ||
        application.keyWindow != (NSWindow *)first)
        return 22;

    NestedEventProbe *nestedProbe = [[NestedEventProbe alloc] init];
    nestedProbe.application = application;
    nestedProbe.nestedEvent =
        [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseUp keyCode:0];
    NSEvent *outerDispatchEvent =
        [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown keyCode:0];
    [outerDispatchEvent pearsSetWindow:(NSWindow *)nestedProbe];
    [nestedProbe.nestedEvent pearsSetWindow:(NSWindow *)activeSheet];
    [application sendEvent:outerDispatchEvent];
    if (!nestedProbe.restoredOuterEvent || application.currentEvent != nil)
        return 52;

    [application pearsWindowDidResignKeyExternally:(NSWindow *)second];
    NSEvent *orphanKeyEvent =
        [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:12];
    [application pearsQueueEvent:orphanKeyEvent forWindow:(NSWindow *)first];
    [application sendEvent:orphanKeyEvent];
    if (first.deliveredEventCount != 0 || application.keyWindow != nil)
        return 23;

    ModalTerminationProbe *terminationProbe = [[ModalTerminationProbe alloc] init];
    [application setDelegate:terminationProbe];
    ModalWindowProbe *terminationModal = [[ModalWindowProbe alloc] init];
    terminationModal.application = application;
    NSModalSession terminationSession =
        [application beginModalSessionForWindow:(NSWindow *)terminationModal];
    if (terminationSession == NULL)
        return 57;
    [application terminate:nil];
    if (terminationProbe.requestCount != 0 ||
        application.modalWindow != (NSWindow *)terminationModal)
        return 58;
    [application endModalSession:terminationSession];
    return terminationProbe.requestCount == 1 && application.modalWindow == nil ? 0 : 59;
}
