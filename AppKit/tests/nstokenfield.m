// SPDX-License-Identifier: MIT
// Minimal token-field API and represented-object fixture.
#import <AppKit/NSTokenField.h>
#import <AppKit/NSTokenFieldCell.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSTokenField *field = [[NSTokenField alloc] initWithFrame:NSMakeRect(0, 0, 240, 24)];
    if (field == nil || field.tokenizingCharacterSet == nil ||
        field.tokenFieldCell == nil)
        return 1;
    field.completionDelay = 0.25;
    field.tokenStyle = 2;
    [field setObjectValue:@[@"alpha", @"beta"]];
    if (field.completionDelay != 0.25 || field.tokenStyle != 2 ||
        [field.stringValue length] == 0)
        return 2;
    return 0;
}
