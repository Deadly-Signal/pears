// SPDX-License-Identifier: MIT
// Focused regression checks for field-editor validation and marked input.
#import <AppKit/NSTextField.h>
#import <Foundation/NSAttributedString.h>
#import "../src/NSTextFieldInput.h"

@interface NSTextFieldEditingDelegate : NSObject <NSTextFieldDelegate>
@property (nonatomic) BOOL allowsChange;
@property (nonatomic) NSUInteger validationCount;
@end

@implementation NSTextFieldEditingDelegate
- (BOOL)control:(id)control textView:(id)view
shouldChangeTextInRange:(NSRange)range replacementString:(NSString *)string
{
    (void)control;
    (void)view;
    (void)range;
    (void)string;
    self.validationCount++;
    return self.allowsChange;
}
@end

int main(void)
{
    NSTextField *field = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 120, 22)];
    field.editable = YES;
    field.stringValue = @"base";
    NSTextFieldEditingDelegate *delegate = [[NSTextFieldEditingDelegate alloc] init];
    delegate.allowsChange = NO;
    field.delegate = delegate;
    [field setMarkedText:@"x" selectedRange:NSMakeRange(1, 0)
         replacementRange:NSMakeRange(1, 2)];
    if (![field.stringValue isEqualToString:@"base"] ||
        delegate.validationCount != 1 || field.hasMarkedText)
        return 1;

    delegate.allowsChange = YES;
    [field setMarkedText:@"xy" selectedRange:NSMakeRange(2, 0)
         replacementRange:NSMakeRange(1, 2)];
    if (![field.stringValue isEqualToString:@"bxyse"] ||
        !field.hasMarkedText ||
        !NSEqualRanges(field.markedRange, NSMakeRange(1, 2)))
        return 2;
    [field insertText:@"漢"];
    if (![field.stringValue isEqualToString:@"b漢se"] || field.hasMarkedText)
        return 3;
    [field setMarkedText:@"z" selectedRange:NSMakeRange(1, 0)
         replacementRange:NSMakeRange(NSNotFound, 0)];
    [field unmarkText];
    if (![field.stringValue isEqualToString:@"b漢zse"] || field.hasMarkedText)
        return 4;

    field.lineBreakStrategy = 0x8000000000000005ULL;
    if (field.lineBreakStrategy != 0x8000000000000005ULL)
        return 5;
    return 0;
}
