// SPDX-License-Identifier: MIT
// Cross-link a table-column model; no table layout is claimed.
#import <AppKit/NSTableColumn.h>

int main(void)
{
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"name"];
    column.title = @"Name";
    column.headerToolTip = @"File name";
    column.minWidth = 40.0;
    column.maxWidth = 180.0;
    column.width = 240.0;
    column.editable = YES;
    column.hidden = YES;
    column.resizingMask = 1;
    return [column.identifier isEqual:@"name"] &&
           [column.title isEqualToString:@"Name"] &&
           column.width == 180.0 && column.minWidth == 40.0 &&
           column.maxWidth == 180.0 && column.editable && column.hidden &&
           column.resizingMask == 1 &&
           [column.headerToolTip isEqualToString:@"File name"] ? 0 : 1;
}
