// SPDX-License-Identifier: MIT
// Cross-link coverage for keyboard focus, action lookup, and key routing.
#import <AppKit/NSApplication.h>
#import <AppKit/NSButtonCell.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSUserDefaults.h>
#import <objc/message.h>

@interface NSEvent (PearsKeyboardFocusFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                          location:(NSPoint)location button:(NSInteger)button
                            deltaX:(double)deltaX deltaY:(double)deltaY
                           precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
@end

@interface PearsKeyboardFocusView : NSView
@property (nonatomic) NSUInteger commandCount;
@property (nonatomic) NSUInteger equivalentCount;
@end

@interface NSView (PearsKeyboardFocusCanBecomeKeyView)
- (BOOL)canBecomeKeyView;
@end

@interface NSWindow (PearsKeyboardFocusFieldEditor)
- (id)fieldEditor:(BOOL)create forObject:(id)object;
- (void)setDefaultButtonCell:(id)cell;
@end

@implementation PearsKeyboardFocusView
- (BOOL)acceptsFirstResponder { return YES; }
- (void)fixtureCommand:(id)sender { (void)sender; self.commandCount++; }
- (BOOL)performKeyEquivalent:(NSEvent *)event
{
    if (event.keyCode != 7)
        return NO;
    self.equivalentCount++;
    return YES;
}
@end

@interface PearsKeyboardFocusControl : NSControl
@end
@implementation PearsKeyboardFocusControl
- (BOOL)acceptsFirstResponder { return self.isEnabled; }
@end

@interface PearsKeyboardFocusButtonCell : NSButtonCell
@property (nonatomic) NSUInteger clickCount;
@end
@implementation PearsKeyboardFocusButtonCell
- (void)performClick:(id)sender
{
    (void)sender;
    self.clickCount++;
}
@end

@interface PearsKeyboardFocusDelegate : NSObject <NSTextFieldDelegate>
@property (nonatomic) BOOL allowEndEditing;
@property (nonatomic) NSUInteger beginCount;
@property (nonatomic) NSUInteger endCount;
@end
@implementation PearsKeyboardFocusDelegate
- (BOOL)control:(id)control textShouldEndEditing:(id)editor
{
    (void)control;
    (void)editor;
    return self.allowEndEditing;
}
- (void)controlTextDidBeginEditing:(id)notification
{
    (void)notification;
    self.beginCount++;
}
- (void)controlTextDidEndEditing:(id)notification
{
    (void)notification;
    self.endCount++;
}
@end

@interface PearsKeyboardFocusWindow : NSWindow
@property (nonatomic, weak) NSResponder *fixtureResponder;
@end

@implementation PearsKeyboardFocusWindow
- (NSResponder *)firstResponder { return self.fixtureResponder ?: self; }
- (BOOL)makeFirstResponder:(NSResponder *)responder
{
    self.fixtureResponder = responder;
    return YES;
}
@end

int main(void)
{
    PearsKeyboardFocusWindow *window = [[PearsKeyboardFocusWindow alloc] init];
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 120, 40)];
    PearsKeyboardFocusView *first =
        [[PearsKeyboardFocusView alloc] initWithFrame:NSMakeRect(0, 0, 30, 20)];
    PearsKeyboardFocusView *second =
        [[PearsKeyboardFocusView alloc] initWithFrame:NSMakeRect(40, 0, 30, 20)];
    [root addSubview:first];
    [root addSubview:second];
    window.contentView = root;
    window.fixtureResponder = first;
    NSApplication *application = [NSApplication sharedApplication];
    SEL becameKey = NSSelectorFromString(@"pearsWindowDidBecomeKey:");
    if ([application respondsToSelector:becameKey])
        ((void (*)(id, SEL, id))objc_msgSend)(application, becameKey, window);

    NSEvent *tab = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:48];
    [window sendEvent:tab];
    if (window.firstResponder != second)
        return 1;
    NSEvent *controlTab = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
        keyCode:48 location:NSZeroPoint button:0 deltaX:0 deltaY:0 precise:NO
        modifierFlags:NSEventModifierFlagControl];
    [window sendEvent:controlTab];
    if (window.firstResponder != first)
        return 2;
    NSEvent *reverseTab = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
        keyCode:48 location:NSZeroPoint button:0 deltaX:0 deltaY:0 precise:NO
        modifierFlags:NSEventModifierFlagShift];
    [window sendEvent:reverseTab];
    if (window.firstResponder != second)
        return 3;
    window.fixtureResponder = first;

    if ([NSApp targetForAction:@selector(fixtureCommand:) to:nil from:window] != first)
        return 4;
    if (![NSApp sendAction:@selector(fixtureCommand:) to:nil from:window] ||
        first.commandCount != 1)
        return 5;

    NSEvent *equivalent = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
                                                      keyCode:7];
    [window makeFirstResponder:first];
    if (![window performKeyEquivalent:equivalent] || first.equivalentCount != 1)
        return 6;
    PearsKeyboardFocusButtonCell *defaultButton =
        [[PearsKeyboardFocusButtonCell alloc] init];
    [window setDefaultButtonCell:defaultButton];
    NSEvent *returnEvent = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
                                                       keyCode:36];
    if (![window performKeyEquivalent:returnEvent] ||
        defaultButton.clickCount != 1)
        return 7;

    NSEvent *routed = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:48];
    [application sendEvent:routed];
    if (window.firstResponder != second)
        return 8;

    PearsKeyboardFocusControl *control =
        [[PearsKeyboardFocusControl alloc] initWithFrame:NSMakeRect(80, 0, 30, 20)];
    [root addSubview:control];
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    id previousFullAccess = [defaults objectForKey:@"NSFullKeyboardAccessEnabled"];
    id previousKeyboardMode = [defaults objectForKey:@"AppleKeyboardUIMode"];
    [defaults setBool:NO forKey:@"NSFullKeyboardAccessEnabled"];
    [defaults setInteger:0 forKey:@"AppleKeyboardUIMode"];
    if (control.canBecomeKeyView)
        return 9;
    [defaults setInteger:2 forKey:@"AppleKeyboardUIMode"];
    if (!control.canBecomeKeyView)
        return 10;
    if (previousFullAccess != nil)
        [defaults setObject:previousFullAccess forKey:@"NSFullKeyboardAccessEnabled"];
    else
        [defaults removeObjectForKey:@"NSFullKeyboardAccessEnabled"];
    if (previousKeyboardMode != nil)
        [defaults setObject:previousKeyboardMode forKey:@"AppleKeyboardUIMode"];
    else
        [defaults removeObjectForKey:@"AppleKeyboardUIMode"];

    NSWindow *editingWindow = [[NSWindow alloc] init];
    NSView *editingRoot =
        [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 40)];
    NSTextField *field =
        [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 80, 20)];
    PearsKeyboardFocusView *other =
        [[PearsKeyboardFocusView alloc] initWithFrame:NSMakeRect(0, 20, 30, 20)];
    PearsKeyboardFocusDelegate *delegate =
        [[PearsKeyboardFocusDelegate alloc] init];
    delegate.allowEndEditing = NO;
    field.editable = YES;
    field.stringValue = @"keyboard";
    field.delegate = delegate;
    [editingRoot addSubview:field];
    [editingRoot addSubview:other];
    editingWindow.contentView = editingRoot;
    if (![editingWindow makeFirstResponder:field] ||
        [editingWindow fieldEditor:NO forObject:field] == nil ||
        delegate.beginCount != 1)
        return 11;
    if ([editingWindow makeFirstResponder:other] ||
        editingWindow.firstResponder != field ||
        [editingWindow fieldEditor:NO forObject:field] == nil ||
        delegate.endCount != 0)
        return 12;
    delegate.allowEndEditing = YES;
    if (![editingWindow makeFirstResponder:other] ||
        editingWindow.firstResponder != other ||
        [editingWindow fieldEditor:NO forObject:field] != nil ||
        delegate.endCount != 1)
        return 13;
    return 0;
}
