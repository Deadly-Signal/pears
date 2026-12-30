// SPDX-License-Identifier: MIT
// Check weak out-of-line NSView key-view link ownership and replacement.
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

    window.autorecalculatesKeyViewLoop = NO;
    firstField.hidden = NO;
    thirdField.enabled = YES;
    [firstField setNextKeyView:thirdField];
    window.focusedResponder = firstField;
    [window sendEvent:tab];
    if (window.firstResponder != thirdField)
        return 10;
    return 0;
}
