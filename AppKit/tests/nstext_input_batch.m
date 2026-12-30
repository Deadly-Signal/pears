// SPDX-License-Identifier: MIT
// Batch coverage for NSText storage and NSTextField input composition.
#import <AppKit/NSText.h>
#import <AppKit/NSTextField.h>
#import <Foundation/NSAttributedString.h>
#import "../src/NSTextFieldInput.h"

int main(void)
{
    NSText *text = [[NSText alloc] initWithFrame:NSZeroRect];
    text.string = @"alpha";
    if (text.attributedString.length != 5)
        return 1;
    text.selectedRange = NSMakeRange(2, NSUIntegerMax);
    if (!NSEqualRanges(text.selectedRange, NSMakeRange(2, 3)))
        return 2;

    NSTextField *field = [[NSTextField alloc] initWithFrame:NSZeroRect];
    field.editable = YES;
    field.stringValue = @"ab";
    field.selectedRange = NSMakeRange(1, 0);
    [field insertText:@"XY"];
    if (![field.stringValue isEqualToString:@"aXYb"] ||
        !NSEqualRanges(field.selectedRange, NSMakeRange(3, 0)))
        return 3;

    [field setMarkedText:@"漢" selectedRange:NSMakeRange(1, 0)
         replacementRange:NSMakeRange(NSNotFound, 0)];
    if (![field.stringValue isEqualToString:@"aX漢b"] ||
        !field.hasMarkedText || !NSEqualRanges(field.markedRange, NSMakeRange(2, 1)))
        return 4;
    [field unmarkText];
    if (field.hasMarkedText)
        return 5;

    [field setInputSourceCharacters:@"é"];
    [field insertText:field.stringValue]; // explicit text delivery remains accepted.
    return [field.stringValue isEqualToString:@"aX漢b"] ? 0 : 6;
}
