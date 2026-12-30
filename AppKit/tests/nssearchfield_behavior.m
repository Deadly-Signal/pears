// SPDX-License-Identifier: MIT
// Search-field geometry and placeholder storage behavior.
#import <AppKit/NSSearchField.h>
#import <AppKit/NSTextFieldCell.h>

int main(void)
{
    NSSearchField *field = [[NSSearchField alloc] initWithFrame:NSMakeRect(3, 4, 120, 24)];
    if (field.searchButtonBounds.size.width <= 0.0 ||
        field.searchTextBounds.size.width >= field.bounds.size.width ||
        !NSEqualRects(field.cancelButtonBounds, NSZeroRect)) return 1;
    field.stringValue = @"query";
    if (field.cancelButtonBounds.size.width <= 0.0 ||
        field.searchTextBounds.size.width >= field.bounds.size.width) return 2;
    [field setUserInterfaceLayoutDirection:2];
    if (field.searchButtonBounds.origin.x <= field.bounds.origin.x) return 3;

    NSTextFieldCell *cell = [[NSTextFieldCell alloc] initTextCell:@""];
    cell.placeholderString = @"Find";
    if (![cell.placeholderString isEqualToString:@"Find"] ||
        [cell drawingRectForBounds:field.bounds].size.width >= field.bounds.size.width) return 4;
    cell.placeholderAttributedString = nil;
    if (cell.placeholderString != nil) return 5;
    return 0;
}
