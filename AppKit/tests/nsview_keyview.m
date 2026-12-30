// SPDX-License-Identifier: MIT
// Check NSView key-view ownership, traversal, root replacement, and transfers.
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSEvent.h>

@interface NSEvent (PearsKeyLoopFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
                           deltaX:(double)deltaX deltaY:(double)deltaY
                          precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
@end

@interface KeyLoopView : NSView
@property BOOL enabled;
@end

@implementation KeyLoopView
- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)isEnabled { return self.enabled; }
@end

@interface KeyLoopWindow : NSWindow
@property (nonatomic, weak) NSResponder *focusedResponder;
@end

@implementation KeyLoopWindow
- (NSResponder *)firstResponder { return self.focusedResponder ?: self; }
- (BOOL)makeFirstResponder:(NSResponder *)responder
{
    self.focusedResponder = responder;
    return YES;
}
@end

@interface WindowTransitionView : NSView
@property (nonatomic) NSUInteger willLeaveWindowCount;
@property (nonatomic) NSUInteger willEnterWindowCount;
@property (nonatomic) NSUInteger didLeaveWindowCount;
@property (nonatomic) NSUInteger didEnterWindowCount;
@end

@implementation WindowTransitionView
- (void)viewWillMoveToWindow:(NSWindow *)window
{
    if (window == nil)
        self.willLeaveWindowCount++;
    else
        self.willEnterWindowCount++;
}
- (void)viewDidMoveToWindow
{
    if (self.window == nil)
        self.didLeaveWindowCount++;
    else
        self.didEnterWindowCount++;
}
@end

int main(void)
{
    NSView *first = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 20.0)];
    NSView *second = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 20.0)];
    NSView *third = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 20.0)];

    [first setNextKeyView:second];
    if (first.nextKeyView != second || second.previousKeyView != first)
        return 1;

    [first setNextKeyView:third];
    if (first.nextKeyView != third || third.previousKeyView != first ||
        second.previousKeyView != nil)
        return 2;

    [second setNextKeyView:third];
    if (second.nextKeyView != third || third.previousKeyView != second ||
        first.nextKeyView != nil)
        return 3;

    [second setNextKeyView:nil];
    if (second.nextKeyView != nil || third.previousKeyView != nil)
        return 4;

    [third setNextKeyView:third];
    if (third.nextKeyView != nil)
        return 5;

    KeyLoopWindow *window = [[KeyLoopWindow alloc] init];
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 40.0)];
    KeyLoopView *firstField = [[KeyLoopView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 20.0)];
    KeyLoopView *secondField = [[KeyLoopView alloc] initWithFrame:NSMakeRect(25.0, 0.0, 20.0, 20.0)];
    KeyLoopView *thirdField = [[KeyLoopView alloc] initWithFrame:NSMakeRect(50.0, 0.0, 20.0, 20.0)];
    firstField.enabled = YES;
    secondField.enabled = YES;
    thirdField.enabled = YES;
    [root addSubview:firstField];
    [root addSubview:secondField];
    [root addSubview:thirdField];
    window.contentView = root;
    window.focusedResponder = firstField;

    NSEvent *tab = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:48];
    [window sendEvent:tab];
    if (window.firstResponder != secondField)
        return 6;
    NSEvent *shiftTab = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
        keyCode:48 location:NSZeroPoint button:0 deltaX:0.0 deltaY:0.0
        precise:NO modifierFlags:NSEventModifierFlagShift];
    [window sendEvent:shiftTab];
    if (window.firstResponder != firstField)
        return 7;

    secondField.hidden = YES;
    window.focusedResponder = firstField;
    [window sendEvent:tab];
    if (window.firstResponder != thirdField)
        return 8;
    thirdField.enabled = NO;
    window.focusedResponder = firstField;
    [window sendEvent:tab];
    if (window.firstResponder != firstField)
        return 9;

    NSView *hitRoot = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 60)];
    NSView *underlay = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 60, 40)];
    NSView *overlay = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 60, 40)];
    [hitRoot addSubview:underlay];
    [hitRoot addSubview:overlay];
    if ([hitRoot hitTest:NSMakePoint(10, 10)] != overlay)
        return 17;
    overlay.ignoresMouseEvents = YES;
    if ([hitRoot hitTest:NSMakePoint(10, 10)] != underlay)
        return 18;
    overlay.ignoresMouseEvents = NO;
    if ([hitRoot hitTest:NSMakePoint(10, 10)] != overlay)
        return 19;

    window.autorecalculatesKeyViewLoop = NO;
    firstField.hidden = NO;
    thirdField.enabled = YES;
    [firstField setNextKeyView:thirdField];
    window.focusedResponder = firstField;
    secondField.hidden = YES;
    if (firstField.nextValidKeyView != thirdField ||
        thirdField.previousValidKeyView != firstField)
        return 20;
    // Tahoe valid-key-view lookup continues through the automatic loop if an
    // explicit path ends on an ineligible view.
    [firstField setNextKeyView:secondField];
    secondField.hidden = YES;
    window.autorecalculatesKeyViewLoop = YES;
    if (firstField.nextValidKeyView != thirdField)
        return 21;
    [firstField setNextKeyView:thirdField];
    secondField.hidden = NO;
    [window sendEvent:tab];
    if (window.firstResponder != thirdField)
        return 10;

    KeyLoopWindow *sourceWindow = [[KeyLoopWindow alloc] init];
    KeyLoopWindow *destinationWindow = [[KeyLoopWindow alloc] init];
    NSView *sourceRoot = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 60)];
    NSView *destinationRoot = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 60)];
    WindowTransitionView *movingRoot =
        [[WindowTransitionView alloc] initWithFrame:NSMakeRect(0, 0, 50, 30)];
    WindowTransitionView *movingChild =
        [[WindowTransitionView alloc] initWithFrame:NSMakeRect(0, 0, 20, 15)];
    [movingRoot addSubview:movingChild];
    sourceWindow.contentView = sourceRoot;
    destinationWindow.contentView = destinationRoot;
    [sourceRoot addSubview:movingRoot];
    movingRoot.willLeaveWindowCount = 0;
    movingRoot.willEnterWindowCount = 0;
    movingRoot.didLeaveWindowCount = 0;
    movingRoot.didEnterWindowCount = 0;
    movingChild.willLeaveWindowCount = 0;
    movingChild.willEnterWindowCount = 0;
    movingChild.didLeaveWindowCount = 0;
    movingChild.didEnterWindowCount = 0;

    [destinationRoot addSubview:movingRoot];
    if (movingRoot.superview != destinationRoot || movingChild.superview != movingRoot ||
        movingRoot.window != destinationWindow || movingChild.window != destinationWindow)
        return 11;
    if (movingRoot.willLeaveWindowCount != 1 || movingRoot.willEnterWindowCount != 1 ||
        movingRoot.didLeaveWindowCount != 1 || movingRoot.didEnterWindowCount != 1 ||
        movingChild.willLeaveWindowCount != 1 || movingChild.willEnterWindowCount != 1 ||
        movingChild.didLeaveWindowCount != 1 || movingChild.didEnterWindowCount != 1)
        return 12;

    NSView *replacementRoot = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 80, 50)];
    sourceWindow.contentView = replacementRoot;
    if (sourceWindow.contentView != replacementRoot || replacementRoot.window != sourceWindow ||
        sourceRoot.window != nil)
        return 13;

    NSView *transferRoot = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 70, 45)];
    sourceWindow.contentView = transferRoot;
    destinationWindow.contentView = transferRoot;
    if (sourceWindow.contentView != nil || destinationWindow.contentView != transferRoot ||
        transferRoot.window != destinationWindow)
        return 14;

    destinationWindow.contentView = destinationRoot;
    WindowTransitionView *rootToSubview =
        [[WindowTransitionView alloc] initWithFrame:NSMakeRect(0, 0, 55, 35)];
    WindowTransitionView *rootChild =
        [[WindowTransitionView alloc] initWithFrame:NSMakeRect(0, 0, 18, 12)];
    [rootToSubview addSubview:rootChild];
    sourceWindow.contentView = rootToSubview;
    [destinationRoot addSubview:rootToSubview];
    if (sourceWindow.contentView != nil || destinationWindow.contentView != destinationRoot ||
        rootToSubview.superview != destinationRoot ||
        rootToSubview.window != destinationWindow || rootChild.window != destinationWindow)
        return 15;
    if (rootToSubview.willLeaveWindowCount != 1 ||
        rootToSubview.willEnterWindowCount != 1 ||
        rootToSubview.didLeaveWindowCount != 1 ||
        rootToSubview.didEnterWindowCount != 1 ||
        rootChild.willLeaveWindowCount != 1 || rootChild.willEnterWindowCount != 1 ||
        rootChild.didLeaveWindowCount != 1 || rootChild.didEnterWindowCount != 1)
        return 16;
    return 0;
}
