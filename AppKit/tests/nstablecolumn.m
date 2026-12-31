// SPDX-License-Identifier: MIT
// Cross-link a table-column model; no table layout is claimed.
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSTableHeaderCell.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSTextFieldCell.h>
#import <AppKit/NSTableView.h>

@interface PearsColumnResizeDelegate : NSObject <NSTableViewDelegate>
@property NSInteger willResizeCount;
@end
@implementation PearsColumnResizeDelegate
- (double)tableView:(id)table column:(id)column willResizeToWidth:(double)width
{
    (void)table;
    (void)column;
    ++self.willResizeCount;
    return width - 5.0;
}
@end

int main(void)
{
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"name"];
    if (column.headerCell == nil || column.dataCell == nil ||
        column.dataCell != [column dataCellForRow:0])
        return 1;
    NSCell *replacementCell = [[NSTextFieldCell alloc] initTextCell:@"value"];
    column.dataCell = replacementCell;
    if (column.dataCell != replacementCell ||
        [column dataCellForRow:7] != replacementCell)
        return 1;
    column.title = @"Name";
    if (![column.headerCell.stringValue isEqualToString:@"Name"])
        return 1;
    NSTableHeaderCell *replacementHeader =
        [[NSTableHeaderCell alloc] initTextCell:@"Old title"];
    column.headerCell = replacementHeader;
    if (![replacementHeader.stringValue isEqualToString:@"Name"])
        return 1;
    column.headerCell = nil;
    if (column.headerCell != nil)
        return 1;
    NSTableHeaderCell *restoredHeader = [[NSTableHeaderCell alloc] init];
    column.headerCell = restoredHeader;
    if (![restoredHeader.stringValue isEqualToString:@"Name"])
        return 1;
    column.title = @"Updated name";
    if (![restoredHeader.stringValue isEqualToString:@"Updated name"])
        return 1;
    column.headerToolTip = @"File name";
    column.minWidth = 40.0;
    column.maxWidth = 180.0;
    column.width = 240.0;
    column.editable = YES;
    column.hidden = YES;
    column.resizingMask = 1;
    if (![column.identifier isEqual:@"name"] ||
        ![column.title isEqualToString:@"Updated name"] ||
        column.width != 180.0 || column.minWidth != 40.0 ||
        column.maxWidth != 180.0 || !column.editable || !column.hidden ||
        column.resizingMask != 1 ||
        ![column.headerToolTip isEqualToString:@"File name"])
        return 1;
    column.resizingMask = 2;
    if (column.resizable || column.resizingMask != 2)
        return 1;
    column.resizable = YES;
    if (!column.resizable || column.resizingMask != 3)
        return 1;
    column.resizingMask = 1;
    if (!column.resizable || column.resizingMask != 1)
        return 1;
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 200.0, 100.0)];
    PearsColumnResizeDelegate *delegate =
        [[PearsColumnResizeDelegate alloc] init];
    table.delegate = delegate;
    [table addTableColumn:column];
    column.width = 100.0;
    if (column.width != 95.0 || delegate.willResizeCount != 1)
        return 2;
    return 0;
}
