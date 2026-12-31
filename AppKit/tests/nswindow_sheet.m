// SPDX-License-Identifier: MIT
// Exercise attached sheet bookkeeping without requiring a WindowServer.
#import <AppKit/NSWindow.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSTextField.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>
#import <AppKit/NSDesktopConstants.h>
#import <objc/runtime.h>
#import "../src/window/window_chrome.h"

@interface NSEvent (PearsChromeFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end
@interface NSWindow (PearsKeyAdmissionFixture)
- (BOOL)pearsCanBecomeKeyWindowWithLiveWindow:(BOOL)liveWindow;
@end
@interface NSWindow (PearsChromeLeaveFixture)
- (void)pearsPointerLeftWindow;
@end
@interface NSWindow (PearsTransitionFixture)
- (void)pearsSetKeyWindowFlag:(BOOL)key;
- (void)pearsSetMainWindowFlag:(BOOL)main;
- (void)pearsPostDidResizeNotification;
@end

@interface WindowResizeNotificationProbe : NSObject
@property NSUInteger notificationCount;
@property (nonatomic, weak) id notificationObject;
- (void)windowDidResize:(NSNotification *)notification;
@end

@implementation WindowResizeNotificationProbe
- (void)windowDidResize:(NSNotification *)notification
{
    self.notificationCount++;
    self.notificationObject = notification.object;
}
@end

@interface SheetFixtureWindow : NSWindow
@property BOOL orderedFront;
@property BOOL orderedOut;
@property BOOL parentDetachedWhenOrderedOut;
@property BOOL keyWindowForFixture;
@property (nonatomic, weak) NSWindow *parentToReenter;
@end

@implementation SheetFixtureWindow
- (void)makeKeyAndOrderFront:(id)sender { (void)sender; self.orderedFront = YES; }
- (BOOL)isKeyWindow { return self.keyWindowForFixture; }
- (BOOL)canBecomeKeyWindow { return self.keyWindowForFixture; }
- (void)orderOut:(id)sender
{
    (void)sender;
    self.parentDetachedWhenOrderedOut = self.sheetParent == nil;
    self.orderedOut = YES;
    [self.parentToReenter endSheet:self returnCode:99];
}
@end

@interface EditingFixtureWindow : NSWindow
@property BOOL endedEditing;
@end

@implementation EditingFixtureWindow
- (BOOL)makeFirstResponder:(NSResponder *)responder
{
    if (responder == nil)
        self.endedEditing = YES;
    return YES;
}
@end

@interface ResponderProbeView : NSView
@property BOOL acceptsFocus;
@property BOOL becomesFirstResponder;
@end

@implementation ResponderProbeView
- (BOOL)acceptsFirstResponder { return self.acceptsFocus; }
- (BOOL)becomeFirstResponder
{
    self.becomesFirstResponder = YES;
    return YES;
}
@end

@interface FocusFixtureWindow : SheetFixtureWindow
@property BOOL rejectFocus;
@end

@implementation FocusFixtureWindow
- (BOOL)makeFirstResponder:(NSResponder *)responder
{
    if (responder != nil && self.rejectFocus)
        return NO;
    return [super makeFirstResponder:responder];
}
@end

@interface KeyAdmissionFixtureWindow : SheetFixtureWindow
@property (nonatomic, weak) NSWindow *fixtureParent;
@property BOOL admitsChild;
@property NSUInteger admissionChecks;
@end

@interface TransitionFixtureWindow : SheetFixtureWindow
@property BOOL visibleForTransition;
@property BOOL admitsKeyTransition;
@property BOOL admitsMainTransition;
@property NSUInteger keyAdmissionCount;
@property NSUInteger mainAdmissionCount;
@end

@implementation TransitionFixtureWindow
- (BOOL)isVisible { return self.visibleForTransition; }
- (BOOL)isKeyWindow { return self.keyWindowForFixture; }
- (BOOL)isMainWindow { return self.keyWindowForFixture; }
- (BOOL)canBecomeKeyWindow
{
    self.keyAdmissionCount++;
    return self.admitsKeyTransition;
}
- (BOOL)canBecomeMainWindow
{
    self.mainAdmissionCount++;
    return self.admitsMainTransition;
}
@end

@implementation KeyAdmissionFixtureWindow
- (NSWindow *)parentWindow { return self.fixtureParent; }
- (BOOL)childWindowCanBecomeKey:(NSWindow *)child
{
    (void)child;
    self.admissionChecks++;
    return self.admitsChild;
}
@end

@interface EndEditingProbe : NSObject <NSTextFieldDelegate>
@property NSUInteger endCount;
@property NSUInteger actionCount;
- (void)commitField:(id)sender;
@end

@implementation EndEditingProbe
- (void)commitField:(id)sender { (void)sender; self.actionCount++; }
- (void)controlTextDidEndEditing:(NSNotification *)notification
{
    if ([notification.object isKindOfClass:[NSTextField class]])
        self.endCount++;
}
@end

@interface FixtureFieldEditor : NSObject
@property (nonatomic, weak) id delegate;
@property NSUInteger unmarkCount;
- (void)unmarkText;
@end
@implementation FixtureFieldEditor
- (void)unmarkText { self.unmarkCount++; }
@end

@interface ChromeFixtureWindow : NSWindow
@property NSInteger closeCount;
@property NSInteger miniaturizeCount;
@property NSInteger zoomCount;
@property NSInteger displayCount;
@end

@implementation ChromeFixtureWindow
- (NSWindowStyleMask)styleMask { return NSWindowStyleMaskTitled; }
- (NSRect)frame { return NSMakeRect(0.0, 0.0, 200.0, 100.0); }
- (BOOL)isKeyWindow { return YES; }
- (void)display { self.displayCount++; }
- (void)performClose:(id)sender { (void)sender; self.closeCount++; }
- (void)performMiniaturize:(id)sender { (void)sender; self.miniaturizeCount++; }
- (void)performZoom:(id)sender { (void)sender; self.zoomCount++; }
- (void)sendPointerType:(NSEventType)type at:(NSPoint)location
{
    NSEvent *event = [[NSEvent alloc] initPearsWithType:type keyCode:0
        location:location button:0];
    [self sendEvent:event];
}
@end

@interface ChromeMetricFixtureWindow : NSWindow
@property double fixtureBackingScale;
@end

@implementation ChromeMetricFixtureWindow
- (NSWindowStyleMask)styleMask { return NSWindowStyleMaskTitled; }
- (NSRect)frame { return NSMakeRect(0.0, 0.0, 200.0, 100.0); }
- (NSScreen *)screen { return (NSScreen *)self; }
- (double)backingScaleFactor { return self.fixtureBackingScale; }
@end

int main(void)
{
    WindowResizeNotificationProbe *resizeProbe =
        [[WindowResizeNotificationProbe alloc] init];
    NSWindow *resizeWindow = [[NSWindow alloc] init];
    NSRect initialResizeFrame = resizeWindow.frame;
    [resizeWindow setContentSize:NSMakeSize(640.0, 480.0)];
    NSRect expectedContentRect =
        [NSWindow contentRectForFrameRect:initialResizeFrame
                                styleMask:resizeWindow.styleMask];
    expectedContentRect.size = NSMakeSize(640.0, 480.0);
    BOOL contentSizeUsesContentRectConversion =
        NSEqualRects(resizeWindow.frame,
                     [NSWindow frameRectForContentRect:expectedContentRect
                                              styleMask:resizeWindow.styleMask]);
    resizeWindow.titleVisibility = NSWindowTitleHidden;
    resizeWindow.titleVisibility = (NSWindowTitleVisibility)99;
    BOOL invalidTitleVisibilityFallsBackToVisible =
        resizeWindow.titleVisibility == NSWindowTitleVisible;
    NSNotificationCenter *notificationCenter = [NSNotificationCenter defaultCenter];
    [notificationCenter addObserver:resizeProbe
                           selector:@selector(windowDidResize:)
                               name:NSWindowDidResizeNotification
                             object:resizeWindow];
    [resizeWindow pearsPostDidResizeNotification];
    BOOL resizeNotificationUsesWindowObject =
        resizeProbe.notificationCount == 1 &&
        resizeProbe.notificationObject == resizeWindow;
    [notificationCenter removeObserver:resizeProbe];

    ChromeFixtureWindow *chrome = [[ChromeFixtureWindow alloc] init];
    ChromeMetricFixtureWindow *metricWindow =
        [[ChromeMetricFixtureWindow alloc] init];
    metricWindow.fixtureBackingScale = 1.0;
    BOOL titlebarMetricAtOneX =
        pears_window_chrome_titlebar_height(metricWindow, 100.0) == 30.0;
    metricWindow.fixtureBackingScale = 1.5;
    BOOL titlebarMetricAtFractionalScale =
        pears_window_chrome_titlebar_height(metricWindow, 100.0) == 30.0;
    metricWindow.fixtureBackingScale = 2.0;
    BOOL titlebarMetricAtTwoX =
        pears_window_chrome_titlebar_height(metricWindow, 100.0) == 30.0 &&
        pears_window_chrome_titlebar_height(metricWindow, 12.0) == 12.0;
    [chrome sendPointerType:NSEventTypeMouseMoved at:NSMakePoint(14.0, 85.0)];
    NSInteger firstHoverDrawCount = chrome.displayCount;
    [chrome sendPointerType:NSEventTypeMouseMoved at:NSMakePoint(14.0, 85.0)];
    BOOL stableHoverAvoidsRedraw = chrome.displayCount == firstHoverDrawCount;
    [chrome sendPointerType:NSEventTypeMouseMoved at:NSMakePoint(31.0, 85.0)];
    BOOL movingAcrossButtonsRedraws = chrome.displayCount > firstHoverDrawCount;
    NSInteger beforePointerLeave = chrome.displayCount;
    [chrome pearsPointerLeftWindow];
    BOOL leavingWindowClearsHover = chrome.displayCount > beforePointerLeave;
    NSInteger afterPointerLeave = chrome.displayCount;
    [chrome pearsPointerLeftWindow];
    leavingWindowClearsHover = leavingWindowClearsHover &&
        chrome.displayCount == afterPointerLeave;
    NSInteger beforePress = chrome.displayCount;
    [chrome sendPointerType:NSEventTypeLeftMouseDown at:NSMakePoint(14.0, 85.0)];
    BOOL pressDoesNotActivate = chrome.closeCount == 0 && chrome.displayCount > beforePress;
    [chrome sendPointerType:NSEventTypeLeftMouseDragged at:NSMakePoint(80.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseUp at:NSMakePoint(80.0, 85.0)];
    BOOL releaseOutsideDoesNotActivate = chrome.closeCount == 0;
    [chrome sendPointerType:NSEventTypeLeftMouseDown at:NSMakePoint(14.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseUp at:NSMakePoint(14.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseDown at:NSMakePoint(31.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseUp at:NSMakePoint(31.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseDown at:NSMakePoint(48.0, 85.0)];
    [chrome sendPointerType:NSEventTypeLeftMouseUp at:NSMakePoint(48.0, 85.0)];
    BOOL allTitlebarButtonsActivateOnMatchingRelease = chrome.closeCount == 1 &&
        chrome.miniaturizeCount == 1 && chrome.zoomCount == 1;

    SheetFixtureWindow *parent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *sheet = [[SheetFixtureWindow alloc] init];
    sheet.parentToReenter = parent;
    __block NSInteger response = -9999;
    __block unsigned int completions = 0;
    __block BOOL completionSawDetachedSheet = NO;
    [parent beginSheet:sheet completionHandler:^(NSInteger value) {
        response = value;
        completions++;
        completionSawDetachedSheet = sheet.sheetParent == nil &&
            parent.attachedSheet == nil && sheet.orderedOut;
    }];
    BOOL attached = parent.attachedSheet == sheet && sheet.sheetParent == parent &&
                    sheet.isSheet && parent.sheets.count == 1 && sheet.orderedFront;
    [parent endSheet:sheet returnCode:42];
    [parent endSheet:sheet returnCode:43];
    BOOL completed = response == 42 && completions == 1 && sheet.orderedOut &&
                     sheet.parentDetachedWhenOrderedOut && completionSawDetachedSheet &&
                     parent.attachedSheet == nil && parent.sheets.count == 0 &&
                     sheet.sheetParent == nil && !sheet.isSheet;

    EditingFixtureWindow *editingWindow = [[EditingFixtureWindow alloc] init];
    Ivar editorSlot = class_getInstanceVariable([NSWindow class], "_fieldEditor");
    if (editorSlot == NULL)
        return 2;
    object_setIvar(editingWindow, editorSlot, [[NSObject alloc] init]);
    [editingWindow endEditingFor:editingWindow];
    BOOL editingEnded = editingWindow.endedEditing;
    editingWindow.endedEditing = NO;
    [editingWindow endEditingFor:[[NSObject alloc] init]];
    BOOL unrelatedEditorPreserved = !editingWindow.endedEditing;
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    EndEditingProbe *endEditingProbe = [[EndEditingProbe alloc] init];
    field.delegate = endEditingProbe;
    field.target = endEditingProbe;
    field.action = @selector(commitField:);
    FixtureFieldEditor *fieldEditor = [[FixtureFieldEditor alloc] init];
    fieldEditor.delegate = field;
    object_setIvar(editingWindow, editorSlot, fieldEditor);
    editingWindow.endedEditing = NO;
    [editingWindow endEditingFor:field];
    BOOL fieldCommitDelivered = editingWindow.endedEditing &&
        endEditingProbe.endCount == 1 && endEditingProbe.actionCount == 1 &&
        fieldEditor.unmarkCount == 1;
    editingWindow.endedEditing = NO;
    object_setIvar(editingWindow, editorSlot, [[NSObject alloc] init]);
    [editingWindow close];
    BOOL closeEndedEditing = editingWindow.endedEditing;
    SheetFixtureWindow *closingParent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *closingSheet = [[SheetFixtureWindow alloc] init];
    __block NSInteger closeResponse = -9999;
    [closingParent beginSheet:closingSheet completionHandler:^(NSInteger value) {
        closeResponse = value;
    }];
    [closingParent close];
    BOOL parentCloseEndedSheet = closeResponse == -1000 &&
        closingParent.attachedSheet == nil && closingSheet.sheetParent == nil &&
        closingSheet.orderedOut;
    SheetFixtureWindow *rejectedSheet = [[SheetFixtureWindow alloc] init];
    [closingParent beginSheet:rejectedSheet completionHandler:nil];
    BOOL closedParentRejectedSheet = closingParent.attachedSheet == nil &&
        rejectedSheet.sheetParent == nil;
    SheetFixtureWindow *sheetCloseParent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *sheetClosingItself = [[SheetFixtureWindow alloc] init];
    __block NSInteger sheetCloseResponse = -9999;
    __block unsigned int sheetCloseCompletions = 0;
    [sheetCloseParent beginSheet:sheetClosingItself completionHandler:^(NSInteger value) {
        sheetCloseResponse = value;
        sheetCloseCompletions++;
    }];
    [sheetClosingItself close];
    BOOL sheetCloseFinishedParentState = sheetCloseResponse == -1000 &&
        sheetCloseCompletions == 1 && sheetCloseParent.attachedSheet == nil &&
        sheetClosingItself.sheetParent == nil;
    SheetFixtureWindow *chainParent = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *chainSheet = [[SheetFixtureWindow alloc] init];
    SheetFixtureWindow *chainChild = [[SheetFixtureWindow alloc] init];
    __block NSUInteger callbackOrder = 0;
    __block NSUInteger childCompletionOrder = 0;
    __block NSUInteger sheetCompletionOrder = 0;
    [chainParent beginSheet:chainSheet completionHandler:^(NSInteger value) {
        if (value == -1000)
            sheetCompletionOrder = ++callbackOrder;
    }];
    [chainSheet beginSheet:chainChild completionHandler:^(NSInteger value) {
        if (value == -1000)
            childCompletionOrder = ++callbackOrder;
    }];
    [chainSheet close];
    BOOL descendantSheetsCompleteFirst = childCompletionOrder == 1 &&
        sheetCompletionOrder == 2 && chainParent.attachedSheet == nil &&
        chainSheet.attachedSheet == nil && chainChild.sheetParent == nil;
    [chainParent beginSheet:chainSheet completionHandler:nil];
    [chainSheet beginSheet:chainChild completionHandler:nil];
    [chainChild beginSheet:chainParent completionHandler:nil];
    BOOL ancestorAttachmentRejected = chainParent.sheetParent == nil &&
        chainParent.attachedSheet == chainSheet &&
        chainSheet.sheetParent == chainParent &&
        chainSheet.attachedSheet == chainChild &&
        chainChild.sheetParent == chainSheet;
    SheetFixtureWindow *otherParent = [[SheetFixtureWindow alloc] init];
    [otherParent beginSheet:chainChild completionHandler:nil];
    BOOL existingParentPreserved = otherParent.attachedSheet == nil &&
        chainChild.sheetParent == chainSheet;
    SheetFixtureWindow *focusWindow = [[SheetFixtureWindow alloc] init];
    NSView *initialFocus = [[NSView alloc] initWithFrame:NSZeroRect];
    focusWindow.contentView = initialFocus;
    focusWindow.initialFirstResponder = initialFocus;
    BOOL initialResponderRoundTrips = focusWindow.initialFirstResponder == initialFocus;
    NSViewController *firstController = [[NSViewController alloc] init];
    NSView *controllerView = [[NSView alloc] initWithFrame:NSMakeRect(1, 2, 30, 40)];
    firstController.view = controllerView;
    focusWindow.contentViewController = firstController;
    BOOL controllerInstallsItsView = focusWindow.contentViewController == firstController &&
        focusWindow.contentView == controllerView && controllerView.window == focusWindow;
    NSViewController *replacementController = [[NSViewController alloc] init];
    NSView *replacementView = [[NSView alloc] initWithFrame:NSMakeRect(3, 4, 50, 60)];
    replacementController.view = replacementView;
    focusWindow.contentViewController = replacementController;
    BOOL controllerReplacementDetachesOldView =
        focusWindow.contentViewController == replacementController &&
        focusWindow.contentView == replacementView &&
        replacementView.window == focusWindow && controllerView.window == nil;
    focusWindow.contentViewController = nil;
    BOOL clearingControllerClearsContent = focusWindow.contentViewController == nil &&
        focusWindow.contentView == nil && replacementView.window == nil;
    ResponderProbeView *firstFocusable =
        [[ResponderProbeView alloc] initWithFrame:NSZeroRect];
    ResponderProbeView *secondFocusable =
        [[ResponderProbeView alloc] initWithFrame:NSZeroRect];
    firstFocusable.acceptsFocus = YES;
    secondFocusable.acceptsFocus = YES;
    NSView *focusRoot = [[NSView alloc] initWithFrame:NSZeroRect];
    [focusRoot addSubview:firstFocusable];
    [focusRoot addSubview:secondFocusable];
    focusWindow.contentView = focusRoot;
    [focusWindow recalculateKeyViewLoop];
    [focusWindow selectKeyViewFollowingView:focusRoot];
    BOOL explicitKeyLoopRebuildSelectsFirstView =
        focusWindow.firstResponder == firstFocusable;
    [focusWindow selectNextKeyView:nil];
    BOOL automaticKeyLoopAdvances = focusWindow.firstResponder == secondFocusable;
    focusWindow.autorecalculatesKeyViewLoop = NO;
    [focusWindow recalculateKeyViewLoop];
    [focusWindow makeFirstResponder:secondFocusable];
    [focusWindow selectNextKeyView:nil];
    BOOL disabledAutomaticLoopLeavesResponder =
        focusWindow.firstResponder == secondFocusable;
    FocusFixtureWindow *activeFocusWindow = [[FocusFixtureWindow alloc] init];
    activeFocusWindow.keyWindowForFixture = YES;
    ResponderProbeView *configuredFocus = [[ResponderProbeView alloc] initWithFrame:NSZeroRect];
    configuredFocus.acceptsFocus = YES;
    activeFocusWindow.contentView = configuredFocus;
    activeFocusWindow.initialFirstResponder = configuredFocus;
    [activeFocusWindow makeKeyAndOrderFront:nil];
    BOOL firstOrderDeliversConfiguredFocus = configuredFocus.becomesFirstResponder &&
        activeFocusWindow.firstResponder == configuredFocus;
    [activeFocusWindow makeFirstResponder:activeFocusWindow];
    [activeFocusWindow makeKeyAndOrderFront:nil];
    BOOL repeatedOrderPreservesWindowResponder =
        activeFocusWindow.firstResponder == activeFocusWindow;
    FocusFixtureWindow *rejectedFocusWindow = [[FocusFixtureWindow alloc] init];
    rejectedFocusWindow.keyWindowForFixture = YES;
    rejectedFocusWindow.rejectFocus = YES;
    ResponderProbeView *rejectedConfiguredFocus =
        [[ResponderProbeView alloc] initWithFrame:NSZeroRect];
    rejectedConfiguredFocus.acceptsFocus = YES;
    rejectedFocusWindow.contentView = rejectedConfiguredFocus;
    rejectedFocusWindow.initialFirstResponder = rejectedConfiguredFocus;
    [rejectedFocusWindow makeKeyAndOrderFront:nil];
    BOOL failedConfiguredFocusFallsBackToWindow =
        rejectedFocusWindow.firstResponder == rejectedFocusWindow;
    KeyAdmissionFixtureWindow *keyParent = [[KeyAdmissionFixtureWindow alloc] init];
    KeyAdmissionFixtureWindow *keyChild = [[KeyAdmissionFixtureWindow alloc] init];
    keyChild.fixtureParent = keyParent;
    keyParent.admitsChild = YES;
    BOOL admittedChildCanBecomeKey =
        [keyChild pearsCanBecomeKeyWindowWithLiveWindow:YES] &&
        keyParent.admissionChecks == 1;
    keyParent.admitsChild = NO;
    keyParent.admissionChecks = 0;
    BOOL rejectedChildCannotBecomeKey =
        ![keyChild pearsCanBecomeKeyWindowWithLiveWindow:YES] &&
        keyParent.admissionChecks == 1;
    KeyAdmissionFixtureWindow *keyRoot = [[KeyAdmissionFixtureWindow alloc] init];
    keyParent.fixtureParent = keyRoot;
    keyParent.admitsChild = YES;
    keyRoot.admitsChild = YES;
    keyParent.admissionChecks = 0;
    keyRoot.admissionChecks = 0;
    BOOL everyAncestorAdmitsKeyTransition =
        [keyChild pearsCanBecomeKeyWindowWithLiveWindow:YES] &&
        keyParent.admissionChecks == 1 && keyRoot.admissionChecks == 1;
    keyRoot.admitsChild = NO;
    keyParent.admissionChecks = 0;
    keyRoot.admissionChecks = 0;
    BOOL rejectingGrandparentBlocksTransition =
        ![keyChild pearsCanBecomeKeyWindowWithLiveWindow:YES] &&
        keyParent.admissionChecks == 1 && keyRoot.admissionChecks == 1;
    TransitionFixtureWindow *transitionWindow =
        [[TransitionFixtureWindow alloc] init];
    transitionWindow.collectionBehavior =
        NSWindowCollectionBehaviorFullScreenPrimary |
        NSWindowCollectionBehaviorFullScreenNone |
        NSWindowCollectionBehaviorCanJoinAllSpaces;
    BOOL conflictingFullScreenBehaviorIsNormalized =
        transitionWindow.collectionBehavior ==
        (NSWindowCollectionBehaviorFullScreenNone |
         NSWindowCollectionBehaviorCanJoinAllSpaces);
    transitionWindow.visibleForTransition = YES;
    transitionWindow.admitsKeyTransition = NO;
    [transitionWindow makeKeyWindow];
    BOOL deniedKeyTransitionPreservesState =
        !transitionWindow.keyWindowForFixture &&
        transitionWindow.keyAdmissionCount == 1;
    transitionWindow.admitsKeyTransition = YES;
    [transitionWindow makeKeyWindow];
    NSUInteger keyAdmissionAfterSuccess = transitionWindow.keyAdmissionCount;
    [transitionWindow makeKeyWindow];
    BOOL keyTransitionIsIdempotent =
        transitionWindow.keyWindowForFixture &&
        transitionWindow.keyAdmissionCount == keyAdmissionAfterSuccess;
    [transitionWindow resignKeyWindow];
    BOOL keyResignationClearsState = !transitionWindow.keyWindowForFixture;
    transitionWindow.keyWindowForFixture = YES;
    transitionWindow.admitsMainTransition = NO;
    [transitionWindow makeMainWindow];
    BOOL deniedMainTransitionPreservesState =
        transitionWindow.keyWindowForFixture &&
        transitionWindow.mainAdmissionCount == 1;
    return titlebarMetricAtOneX && titlebarMetricAtFractionalScale &&
        titlebarMetricAtTwoX && resizeNotificationUsesWindowObject &&
        contentSizeUsesContentRectConversion &&
        invalidTitleVisibilityFallsBackToVisible &&
        stableHoverAvoidsRedraw && movingAcrossButtonsRedraws &&
        leavingWindowClearsHover && pressDoesNotActivate && releaseOutsideDoesNotActivate &&
        allTitlebarButtonsActivateOnMatchingRelease && attached && completed &&
        editingEnded && unrelatedEditorPreserved && fieldCommitDelivered &&
        closeEndedEditing &&
        parentCloseEndedSheet && closedParentRejectedSheet &&
        sheetCloseFinishedParentState && descendantSheetsCompleteFirst &&
        ancestorAttachmentRejected && existingParentPreserved &&
        initialResponderRoundTrips && firstOrderDeliversConfiguredFocus &&
        repeatedOrderPreservesWindowResponder &&
        failedConfiguredFocusFallsBackToWindow &&
        explicitKeyLoopRebuildSelectsFirstView && automaticKeyLoopAdvances &&
        disabledAutomaticLoopLeavesResponder && controllerInstallsItsView &&
        admittedChildCanBecomeKey && rejectedChildCannotBecomeKey &&
        everyAncestorAdmitsKeyTransition && rejectingGrandparentBlocksTransition &&
        controllerReplacementDetachesOldView && clearingControllerClearsContent &&
        deniedKeyTransitionPreservesState && keyTransitionIsIdempotent &&
        keyResignationClearsState && deniedMainTransitionPreservesState &&
        conflictingFullScreenBehaviorIsNormalized ? 0 : 1;
}
