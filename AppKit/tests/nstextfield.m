// SPDX-License-Identifier: MIT
// Basic NSTextField construction, inherited value storage, and presentation state.
#import <AppKit/NSTextField.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNotification.h>
#import "../src/NSTextFieldInput.h"

@interface NSEvent (PearsTextFieldFixtureCreation)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
@end

@interface TextFieldEditingProbe : NSObject <NSTextFieldDelegate>
@property (nonatomic) NSUInteger delegateEndCount;
@property (nonatomic) NSUInteger notificationCount;
@property (nonatomic) BOOL allowsEndEditing;
@property (nonatomic, strong) NSNotification *lastNotification;
- (BOOL)control:(id)control textShouldEndEditing:(id)editor;
- (void)controlTextDidEndEditing:(NSNotification *)notification;
- (void)recordEndNotification:(NSNotification *)notification;
@end

@implementation TextFieldEditingProbe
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
- (void)recordEndNotification:(NSNotification *)notification
{
    self.notificationCount++;
    self.lastNotification = notification;
}
@end

int main(void)
{
    NSTextField *field = [NSTextField textFieldWithString:@"hello"];
    if (field == nil || ![field.stringValue isEqualToString:@"hello"] ||
        ![field.objectValue isEqual:@"hello"])
        return 1;

    field.placeholderString = @"name";
    field.placeholderAttributedString = [[NSAttributedString alloc]
        initWithString:@"email"];
    field.editable = YES;
    field.selectable = NO;
    field.bordered = NO;
    field.drawsBackground = NO;
    field.textAlignment = 2;
    field.lineBreakStrategy = 3;
    field.maximumNumberOfLines = 3;
    if (![field.placeholderString isEqualToString:@"email"] ||
        ![field.placeholderAttributedString.string isEqualToString:@"email"] ||
        !field.isEditable ||
        field.isSelectable || field.isBordered || field.drawsBackground ||
        field.textAlignment != 2 || field.lineBreakStrategy != 3 ||
        field.maximumNumberOfLines != 3)
        return 2;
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

    field.editable = NO;
    field.selectedRange = NSMakeRange(1, 0);
    [field insertText:@"ignored"];
    if (![field.stringValue isEqualToString:@"ac"])
        return 12;
    field.enabled = NO;
    if ([field acceptsFirstResponder])
        return 13;

    TextFieldEditingProbe *probe = [[TextFieldEditingProbe alloc] init];
    field.delegate = probe;
    if (field.delegate != probe)
        return 14;
    if ([field resignFirstResponder])
        return 15;
    probe.allowsEndEditing = YES;
    if (![field resignFirstResponder])
        return 16;
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:probe
               selector:@selector(recordEndNotification:)
                   name:NSControlTextDidEndEditingNotification
                 object:field];
    NSDictionary *userInfo = @{@"reason": @"fixture"};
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
        return 17;
    return 0;
}
