// SPDX-License-Identifier: MIT
// Basic NSTextField construction, inherited value storage, and presentation state.
#import <AppKit/NSTextField.h>

int main(void)
{
    NSTextField *field = [NSTextField textFieldWithString:@"hello"];
    if (field == nil || ![field.stringValue isEqualToString:@"hello"] ||
        ![field.objectValue isEqual:@"hello"])
        return 1;

    field.placeholderString = @"name";
    field.editable = YES;
    field.selectable = NO;
    field.bordered = NO;
    field.drawsBackground = NO;
    field.textAlignment = 2;
    field.lineBreakStrategy = 3;
    if (![field.placeholderString isEqualToString:@"name"] || !field.isEditable ||
        field.isSelectable || field.isBordered || field.drawsBackground ||
        field.textAlignment != 2 || field.lineBreakStrategy != 3)
        return 2;
    return 0;
}
