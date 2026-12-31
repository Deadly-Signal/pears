// SPDX-License-Identifier: MIT
// Secure text, token completion, token attachment, and combo interaction fixture.
#import <AppKit/NSSecureTextField.h>
#import <AppKit/NSSecureTextFieldCell.h>
#import <AppKit/NSSecureTextView.h>
#import <AppKit/NSTokenTextView.h>
#import <AppKit/NSTokenField.h>
#import <AppKit/NSTokenFieldCell.h>
#import <AppKit/NSTokenAttachment.h>
#import <AppKit/NSComboBox.h>
#import <AppKit/NSComboBoxCell.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

int main(void)
{
    NSSecureTextField *secure = [[NSSecureTextField alloc]
        initWithFrame:NSMakeRect(0, 0, 180, 24)];
    secure.stringValue = @"hidden";
    if (secure == nil || ![secure.cell isKindOfClass:[NSSecureTextFieldCell class]] ||
        ![[(NSSecureTextFieldCell *)secure.cell stringValue] isEqualToString:@"••••••"] ||
        [(NSSecureTextFieldCell *)secure.cell validatePasswordSessionValue:nil])
        return 1;

    NSSecureTextView *secureView = [[NSSecureTextView alloc]
        initWithFrame:NSMakeRect(0, 0, 180, 40)];
    NSRect caps = NSZeroRect, numeric = NSZeroRect;
    [secureView getCapsLockRect:&caps numLockRect:&numeric];
    if (secureView == nil || secureView.writablePasteboardTypes.count != 0 ||
        !NSIsEmptyRect(caps) || !NSIsEmptyRect(numeric))
        return 2;

    NSTokenTextView *tokenView = [[NSTokenTextView alloc]
        initWithFrame:NSMakeRect(0, 0, 200, 30)];
    tokenView.string = @"alpha,beta";
    tokenView.selectedRange = NSMakeRange(7, 0);
    if (tokenView.rangeForUserCompletion.location != 6 ||
        tokenView.rangeForUserCompletion.length != 1)
        return 3;

    NSTokenField *tokenField = [[NSTokenField alloc]
        initWithFrame:NSMakeRect(0, 0, 220, 24)];
    [tokenField setObjectValue:@[@"alpha", @"beta"]];
    NSTokenAttachmentCell *attachment = [[NSTokenAttachmentCell alloc] init];
    attachment.representedObject = @"alpha";
    NSTokenAttachment *tokenAttachment = [[NSTokenAttachment alloc] initWithDelegate:tokenField];
    tokenAttachment.attachmentCell = attachment;
    if (tokenField.tokenFieldCell == nil || attachment.cellSize.width <= 0 ||
        tokenAttachment.attachmentCell != attachment ||
        ![attachment.representedObject isEqual:@"alpha"])
        return 4;

    NSComboBox *combo = [[NSComboBox alloc] initWithFrame:NSMakeRect(0, 0, 180, 24)];
    combo.completes = YES;
    [combo addItemsWithObjectValues:@[@"Alpha", @"Alpine", @"Beta"]];
    if (combo.numberOfItems != 3 ||
        ![[combo comboBox:combo completedString:@"Al"] isEqualToString:@"Al"] ||
        ![((id (*)(id, SEL))objc_msgSend)(combo,
            @selector(accessibilityValueAttribute)) isEqual:combo.stringValue ?: @""])
        return 5;
    [combo selectItemAtIndex:2];
    if (combo.indexOfSelectedItem != 2 ||
        ![combo.objectValueOfSelectedItem isEqualToString:@"Beta"])
        return 6;
    NSComboBoxCell *comboCell = [[NSComboBoxCell alloc] initTextCell:@""];
    comboCell.completes = YES;
    [comboCell addItemsWithObjectValues:@[@"Alpha", @"Beta"]];
    if (![[comboCell completedString:@"Al"] isEqualToString:@"Alpha"])
        return 7;
    return 0;
}
