// SPDX-License-Identifier: MIT
// Basic NSTextField construction, inherited value storage, and presentation state.
#import <AppKit/NSTextField.h>
#import <AppKit/NSTextFieldCell.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNotification.h>
#import <objc/runtime.h>
#import "../src/NSTextFieldInput.h"

@interface NSEvent (PearsTextFieldFixtureCreation)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
                           deltaX:(double)deltaX deltaY:(double)deltaY
                          precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
@end

static NSEvent *TextFieldKeyEvent(unsigned short keyCode, NSEventModifierFlags flags)
{
    return [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown keyCode:keyCode
        location:NSZeroPoint button:0 deltaX:0.0 deltaY:0.0 precise:NO
        modifierFlags:flags];
}

@interface TextFieldActionProbe : NSObject <NSTextFieldDelegate>
@property (nonatomic) NSUInteger actionCount;
@property (nonatomic) NSUInteger changeCount;
@property (nonatomic) NSUInteger endCount;
@property (nonatomic, copy) NSString *committedValue;
- (void)commitTextField:(NSTextField *)field;
- (void)controlTextDidChange:(NSNotification *)notification;
- (void)controlTextDidEndEditing:(NSNotification *)notification;
@end

@implementation TextFieldActionProbe
- (void)commitTextField:(NSTextField *)field
{
    self.actionCount++;
    self.committedValue = field.stringValue;
}
- (void)controlTextDidChange:(NSNotification *)notification
{
    if ([notification.object isKindOfClass:[NSTextField class]])
        self.changeCount++;
}
- (void)controlTextDidEndEditing:(NSNotification *)notification
{
    if ([notification.object isKindOfClass:[NSTextField class]])
        self.endCount++;
}
@end

@interface TextFieldEditingProbe : NSObject <NSTextFieldDelegate>
@property (nonatomic) NSUInteger delegateBeginCount;
@property (nonatomic) NSUInteger delegateEndCount;
@property (nonatomic) NSUInteger changeCount;
@property (nonatomic) NSUInteger notificationCount;
@property (nonatomic) NSUInteger commandCount;
@property (nonatomic) BOOL allowsEndEditing;
@property (nonatomic) BOOL allowsBeginEditing;
@property (nonatomic) BOOL consumesCommands;
@property (nonatomic) SEL lastCommand;
@property (nonatomic, strong) NSNotification *lastNotification;
- (BOOL)control:(id)control textShouldEndEditing:(id)editor;
- (BOOL)control:(id)control textShouldBeginEditing:(id)editor;
- (BOOL)control:(id)control textShouldEndEditing:(id)editor;
- (void)controlTextDidEndEditing:(NSNotification *)notification;
- (void)controlTextDidBeginEditing:(NSNotification *)notification;
- (void)recordEndNotification:(NSNotification *)notification;
- (BOOL)control:(id)control textView:(id)view doCommandBySelector:(SEL)selector;
@end

@implementation TextFieldEditingProbe
- (BOOL)control:(id)control textShouldBeginEditing:(id)editor
{
    (void)control;
    (void)editor;
    return self.allowsBeginEditing;
}
- (void)controlTextDidBeginEditing:(NSNotification *)notification
{
    self.delegateBeginCount++;
    self.lastNotification = notification;
}
- (BOOL)control:(id)control textShouldEndEditing:(id)editor
{
    (void)control;
    (void)editor;
    return self.allowsEndEditing;
}
- (void)controlTextDidEndEditing:(NSNotification *)notification
{
    self.delegateEndCount++;
    self.lastNotification = notification;
}
- (void)controlTextDidChange:(NSNotification *)notification
{
    self.changeCount++;
    self.lastNotification = notification;
}
- (void)recordEndNotification:(NSNotification *)notification
{
    self.notificationCount++;
    self.lastNotification = notification;
}
- (BOOL)control:(id)control textView:(id)view doCommandBySelector:(SEL)selector
{
    if (control != view)
        return NO;
    self.commandCount++;
    self.lastCommand = selector;
    return self.consumesCommands;
}
@end

@interface TextFieldLayoutProbe : NSTextField
@property (nonatomic) NSUInteger intrinsicInvalidationCount;
@property (nonatomic) NSUInteger displayInvalidationCount;
@end

@implementation TextFieldLayoutProbe
- (void)invalidateIntrinsicContentSize
{
    self.intrinsicInvalidationCount++;
    [super invalidateIntrinsicContentSize];
}
- (void)setNeedsDisplay:(BOOL)needsDisplay
{
    if (needsDisplay)
        self.displayInvalidationCount++;
    [super setNeedsDisplay:needsDisplay];
}
@end

int main(void)
{
    NSTextFieldCell *cell = [[NSTextFieldCell alloc] initTextCell:@"cell"];
    if (cell.isEditable || cell.isSelectable)
        return 45;
    [cell setEditable:YES];
    [cell setSelectable:YES];
    if (!cell.isEditable || !cell.isSelectable)
        return 46;
    [cell setEditable:NO];
    [cell setSelectable:NO];
    if (cell.isEditable || cell.isSelectable)
        return 47;
    cell.placeholderString = @"plain";
    if (![cell.placeholderString isEqualToString:@"plain"] ||
        cell.placeholderAttributedString != nil)
        return 32;
    cell.placeholderAttributedString = [[NSAttributedString alloc]
        initWithString:@"styled"];
    if (![cell.placeholderString isEqualToString:@"styled"] ||
        ![cell.placeholderAttributedString.string isEqualToString:@"styled"])
        return 33;
    cell.placeholderString = @"replacement";
    if (![cell.placeholderString isEqualToString:@"replacement"] ||
        cell.placeholderAttributedString != nil)
        return 34;
    NSArray *locales = @[@"en_US", @"fr_FR"];
    cell.allowedInputSourceLocales = locales;
    if (![cell.allowedInputSourceLocales isEqualToArray:locales])
        return 35;
    cell.allowedInputSourceLocales = nil;
    if (cell.allowedInputSourceLocales != nil)
        return 36;
    if ([cell _wantsContentAwareTypesettingLanguage])
        return 37;
    [cell _setWantsContentAwareTypesettingLanguage:YES];
    if (![cell _wantsContentAwareTypesettingLanguage])
        return 38;
    [cell _setWantsContentAwareTypesettingLanguage:NO];
    if ([cell _wantsContentAwareTypesettingLanguage])
        return 39;

    NSTextField *field = [NSTextField textFieldWithString:@"hello"];
    if (field == nil || ![field.stringValue isEqualToString:@"hello"] ||
        ![field.objectValue isEqual:@"hello"])
        return 1;

    TextFieldLayoutProbe *layoutProbe = [[TextFieldLayoutProbe alloc]
        initWithFrame:NSMakeRect(0, 0, 80, 20)];
    layoutProbe.lineBreakStrategy = 3;
    NSUInteger invalidationsAfterStrategyChange =
        layoutProbe.intrinsicInvalidationCount;
    layoutProbe.lineBreakStrategy = 3;
    if (layoutProbe.lineBreakStrategy != 3 ||
        invalidationsAfterStrategyChange != 1 ||
        layoutProbe.intrinsicInvalidationCount != invalidationsAfterStrategyChange)
        return 52;
    layoutProbe.lineBreakStrategy = 0;
    if (layoutProbe.intrinsicInvalidationCount != invalidationsAfterStrategyChange + 1)
        return 53;
    layoutProbe.textAlignment = 1;
    NSUInteger displayInvalidationsAfterAlignmentChange =
        layoutProbe.displayInvalidationCount;
    layoutProbe.textAlignment = 1;
    if (layoutProbe.textAlignment != 1 ||
        displayInvalidationsAfterAlignmentChange == 0 ||
        layoutProbe.displayInvalidationCount != displayInvalidationsAfterAlignmentChange)
        return 54;
    layoutProbe.textAlignment = 2;
    if (layoutProbe.displayInvalidationCount != displayInvalidationsAfterAlignmentChange + 1)
        return 55;

    field.placeholderString = @"name";
    field.placeholderAttributedString = [[NSAttributedString alloc]
        initWithString:@"email"];
    NSArray *placeholderVariants = @[@"first", @"second"];
    NSArray *attributedVariants = @[
        [[NSAttributedString alloc] initWithString:@"styled first"],
        [[NSAttributedString alloc] initWithString:@"styled second"]
    ];
    field.placeholderStrings = placeholderVariants;
    field.placeholderAttributedStrings = attributedVariants;
    if (![field.placeholderStrings isEqualToArray:placeholderVariants] ||
        ![field.placeholderAttributedStrings isEqualToArray:attributedVariants])
        return 48;
    field.placeholderStrings = nil;
    field.placeholderAttributedStrings = nil;
    if (field.placeholderStrings != nil ||
        field.placeholderAttributedStrings != nil)
        return 49;
    field.editable = YES;
    field.selectable = NO;
    field.bordered = NO;
    field.drawsBackground = NO;
    field.textAlignment = 2;
    field.lineBreakStrategy = 3;
    field.maximumNumberOfLines = 3;
    field.bezelStyle = 2;
    field.controlSize = 1;
    if (![field.placeholderString isEqualToString:@"email"] ||
        ![field.placeholderAttributedString.string isEqualToString:@"email"] ||
        !field.isEditable ||
        field.isSelectable || field.isBordered || field.drawsBackground ||
        field.textAlignment != 2 || field.lineBreakStrategy != 3 ||
        field.maximumNumberOfLines != 3 || field.bezelStyle != 2 ||
        field.controlSize != 1)
        return 2;
    field.bezelStyle = 11;
    field.controlSize = 2;
    if (field.bezelStyle != 11 || field.controlSize != 2)
        return 31;
    field.maximumNumberOfLines = -1;
    if (field.maximumNumberOfLines != 0)
        return 3;
    field.maximumNumberOfLines = 1;
    field.placeholderString = @"name";
    if (![field.placeholderString isEqualToString:@"name"] ||
        field.placeholderAttributedString != nil)
        return 4;

    field.selectable = YES;
    [field selectText:nil];
    if (field.selectedRange.location != 0 || field.selectedRange.length != 5)
        return 5;
    [field insertText:@"pear"];
    if (![field.stringValue isEqualToString:@"pear"] ||
        field.selectedRange.location != 4 || field.selectedRange.length != 0)
        return 6;

    field.stringValue = @"A\U0001F600B";
    field.selectedRange = NSMakeRange(3, 0);
    [field deleteBackward:nil];
    if (![field.stringValue isEqualToString:@"AB"] ||
        field.selectedRange.location != 1)
        return 7;
    [field deleteForward:nil];
    if (![field.stringValue isEqualToString:@"A"])
        return 8;

    field.stringValue = @"Ae\u0301B";
    field.selectedRange = NSMakeRange(3, 0);
    [field deleteBackward:nil];
    if (![field.stringValue isEqualToString:@"AB"] ||
        field.selectedRange.location != 1)
        return 9;

    field.stringValue = @"abc";
    field.selectedRange = NSMakeRange(2, 0);
    NSEvent *leftArrow = [[NSEvent alloc]
        initPearsWithType:NSEventTypeKeyDown keyCode:123];
    [field keyDown:leftArrow];
    if (field.selectedRange.location != 1 || field.selectedRange.length != 0)
        return 10;

    field.selectedRange = NSMakeRange(1, 1);
    [field insertText:@""];
    if (![field.stringValue isEqualToString:@"ac"] ||
        field.selectedRange.location != 1)
        return 11;

    TextFieldActionProbe *actionProbe = [[TextFieldActionProbe alloc] init];
    field.delegate = actionProbe;
    field.target = actionProbe;
    field.action = @selector(commitTextField:);
    field.stringValue = @"";
    field.selectedRange = NSMakeRange(0, 0);
    // The fixture supplies active-layout output explicitly; key positions are
    // not interpreted as a hard-coded US ANSI keyboard layout.
    [field setInputSourceCharactersForKeyCode:0 characters:@"a"];
    [field setInputSourceCharactersForKeyCode:1 characters:@"S"];
    [field setInputSourceCharactersForKeyCode:2 characters:@"D"];
    [field setInputSourceCharactersForKeyCode:3 characters:@"f"];
    [field setInputSourceCharactersForKeyCode:18 characters:@"1"];
    [field setInputSourceCharactersForKeyCode:19 characters:@"!"];
    [field keyDown:TextFieldKeyEvent(0, 0)];
    [field keyDown:TextFieldKeyEvent(1, NSEventModifierFlagShift)];
    [field keyDown:TextFieldKeyEvent(2, NSEventModifierFlagCapsLock)];
    [field keyDown:TextFieldKeyEvent(3, NSEventModifierFlagShift |
                                         NSEventModifierFlagCapsLock)];
    [field keyDown:TextFieldKeyEvent(18, 0)];
    [field keyDown:TextFieldKeyEvent(19, NSEventModifierFlagShift)];
    if (![field.stringValue isEqualToString:@"aSDf1!"] ||
        field.selectedRange.location != field.stringValue.length)
        return 12;
    [field keyDown:TextFieldKeyEvent(1, NSEventModifierFlagCommand)];
    [field keyDown:TextFieldKeyEvent(1, NSEventModifierFlagControl)];
    if (![field.stringValue isEqualToString:@"aSDf1!"])
        return 13;

    if (actionProbe.changeCount != 6)
        return 13;
    [field keyDown:TextFieldKeyEvent(36, 0)];
    if (actionProbe.actionCount != 1 || actionProbe.endCount != 1 ||
        ![actionProbe.committedValue isEqualToString:@"aSDf1!"])
        return 14;

    field.stringValue = @"AB";
    field.selectedRange = NSMakeRange(2, 0);
    [field keyDown:TextFieldKeyEvent(51, 0)];
    [field keyDown:TextFieldKeyEvent(117, 0)];
    if (![field.stringValue isEqualToString:@""])
        return 15;

    field.stringValue = @"abcd";
    field.selectedRange = NSMakeRange(1, 2);
    [field deleteForward:nil];
    [field keyDown:TextFieldKeyEvent(124, NSEventModifierFlagShift)];
    if (![field.stringValue isEqualToString:@"ad"] ||
        field.selectedRange.location != 2 || field.selectedRange.length != 0)
        return 30;

    field.stringValue = @"abc";
    field.selectedRange = NSMakeRange(1, 0);
    [field keyDown:TextFieldKeyEvent(124, NSEventModifierFlagShift)];
    if (field.selectedRange.location != 1 || field.selectedRange.length != 1)
        return 16;

    field.stringValue = @"one two";
    field.selectedRange = NSMakeRange(field.stringValue.length, 0);
    [field keyDown:TextFieldKeyEvent(123, NSEventModifierFlagOption)];
    if (field.selectedRange.location != 4 || field.selectedRange.length != 0)
        return 27;
    [field keyDown:TextFieldKeyEvent(123, NSEventModifierFlagOption |
                                        NSEventModifierFlagShift)];
    if (field.selectedRange.location != 0 || field.selectedRange.length != 4)
        return 28;
    [field keyDown:TextFieldKeyEvent(124, NSEventModifierFlagCommand)];
    if (field.selectedRange.location != field.stringValue.length ||
        field.selectedRange.length != 0)
        return 29;

    field.stringValue = @"ac";
    field.editable = NO;
    field.selectedRange = NSMakeRange(1, 0);
    [field insertText:@"ignored"];
    if (![field.stringValue isEqualToString:@"ac"])
        return 17;
    field.enabled = NO;
    if ([field acceptsFirstResponder])
        return 18;

    TextFieldEditingProbe *probe = [[TextFieldEditingProbe alloc] init];
    field.delegate = probe;
    if (field.delegate != probe)
        return 19;
    field.enabled = YES;
    field.editable = YES;
    if ([field textShouldBeginEditing:field])
        return 42;
    probe.allowsBeginEditing = YES;
    if (![field textShouldBeginEditing:field])
        return 43;
    field.editable = NO;
    if ([field textShouldBeginEditing:field])
        return 44;
    field.editable = YES;
    if (![field textShouldEndEditing:field])
        return 50;
    probe.allowsEndEditing = NO;
    if ([field textShouldEndEditing:field])
        return 51;
    probe.allowsEndEditing = YES;
    if ([field resignFirstResponder])
        return 20;
    probe.allowsEndEditing = YES;
    if (![field resignFirstResponder])
        return 21;
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    NSDictionary *userInfo = @{@"reason": @"fixture"};
    [center addObserver:probe
               selector:@selector(recordEndNotification:)
                   name:NSControlTextDidBeginEditingNotification
                 object:field];
    NSNotification *beginNotification = [NSNotification
        notificationWithName:@"NSTextFieldFixtureDidBeginEditing"
                      object:field
                    userInfo:userInfo];
    [field textDidBeginEditing:beginNotification];
    [center removeObserver:probe
                      name:NSControlTextDidBeginEditingNotification
                    object:field];
    if (probe.delegateBeginCount != 1 || probe.notificationCount != 1 ||
        probe.lastNotification.object != field ||
        ![probe.lastNotification.userInfo isEqual:userInfo])
        return 41;
    probe.notificationCount = 0;
    [center addObserver:probe
               selector:@selector(recordEndNotification:)
                   name:NSControlTextDidEndEditingNotification
                 object:field];
    NSNotification *editingNotification = [NSNotification
        notificationWithName:@"NSTextFieldFixtureDidEndEditing"
                      object:field
                    userInfo:userInfo];
    [field textDidEndEditing:editingNotification];
    [center removeObserver:probe
                      name:NSControlTextDidEndEditingNotification
                    object:field];
    if (probe.delegateEndCount != 1 || probe.notificationCount != 1 ||
        probe.lastNotification.object != field ||
        ![probe.lastNotification.userInfo isEqual:userInfo])
        return 22;

    probe.changeCount = 0;
    probe.notificationCount = 0;
    [center addObserver:probe
               selector:@selector(recordEndNotification:)
                   name:NSControlTextDidChangeNotification
                 object:field];
    NSNotification *changeNotification = [NSNotification
        notificationWithName:@"NSTextFieldFixtureDidChange"
                      object:field
                    userInfo:userInfo];
    [field textDidChange:changeNotification];
    [center removeObserver:probe
                      name:NSControlTextDidChangeNotification
                    object:field];
    if (probe.changeCount != 1 || probe.notificationCount != 1 ||
        probe.lastNotification.object != field ||
        ![probe.lastNotification.userInfo isEqual:userInfo])
        return 40;

    field.enabled = YES;
    field.editable = YES;
    field.stringValue = @"abcd";
    field.selectedRange = NSMakeRange(1, 0);
    probe.consumesCommands = YES;
    [field doCommandBySelector:sel_registerName("moveToEndOfLine:")];
    if (probe.commandCount != 1 ||
        probe.lastCommand != sel_registerName("moveToEndOfLine:") ||
        field.selectedRange.location != 1)
        return 23;

    probe.consumesCommands = NO;
    [field doCommandBySelector:sel_registerName("moveToEndOfLine:")];
    if (field.selectedRange.location != 4 || field.selectedRange.length != 0)
        return 24;
    [field doCommandBySelector:sel_registerName("moveLeftAndModifySelection:")];
    if (field.selectedRange.location != 3 || field.selectedRange.length != 1)
        return 25;
    [field doCommandBySelector:sel_registerName("selectAll:")];
    if (field.selectedRange.location != 0 || field.selectedRange.length != 4)
        return 26;
    return 0;
}
