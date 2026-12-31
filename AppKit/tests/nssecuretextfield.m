// SPDX-License-Identifier: MIT
// Minimal secure text-field masking fixture.
#import <AppKit/NSSecureTextField.h>
#import <AppKit/NSSecureTextFieldCell.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSSecureTextField *field =
        [[NSSecureTextField alloc] initWithFrame:NSMakeRect(0, 0, 160, 24)];
    if (field == nil || ![field.cell isKindOfClass:[NSSecureTextFieldCell class]])
        return 1;
    [field setStringValue:@"secret"];
    NSSecureTextFieldCell *cell = (NSSecureTextFieldCell *)field.cell;
    cell.echosBullets = YES;
    if ([cell.stringValue isEqualToString:@"secret"] ||
        [cell.stringValue length] != 6)
        return 2;
    return 0;
}
