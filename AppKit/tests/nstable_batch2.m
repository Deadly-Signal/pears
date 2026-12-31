// SPDX-License-Identifier: MIT
// Focused table resize, cell synchronization, and header-sort checks.
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSTableCellView.h>
#import <AppKit/NSTableHeaderCell.h>
#import <Foundation/NSSortDescriptor.h>
#import <AppKit/NSEvent.h>

@interface NSTableView (PearsTableBatchTesting)
- (void)_synchronizeCellView:(NSView *)view column:(NSInteger)column
                         row:(NSInteger)row;
- (void)recycleView:(NSView *)view;
@end

@interface PearsTableBatchDelegate : NSObject <NSTableViewDelegate>
@property (nonatomic) NSInteger resizeCalls;
@property (nonatomic) NSInteger clickCalls;
@end

@implementation PearsTableBatchDelegate
- (double)tableView:(NSTableView *)table column:(NSTableColumn *)column
    willResizeToWidth:(double)width
{
    (void)table;
    (void)column;
    self.resizeCalls++;
    return width > 140.0 ? 140.0 : width;
}
- (void)tableView:(NSTableView *)table didClickTableColumn:(NSTableColumn *)column
{
    (void)table;
    (void)column;
    self.clickCalls++;
}
- (NSView *)tableView:(NSTableView *)table viewForTableColumn:(NSTableColumn *)column
                  row:(NSInteger)row
{
    (void)table;
    (void)column;
    (void)row;
    NSTableCellView *cell = [[NSTableCellView alloc]
        initWithFrame:NSMakeRect(0, 0, 1, 1)];
    return cell;
}
@end

@interface PearsTableBatchEvent : NSObject
@property NSPoint location;
@end
@implementation PearsTableBatchEvent
- (NSPoint)locationInWindow { return self.location; }
- (unsigned long long)modifierFlags { return 0; }
@end

@interface PearsTableReusableCellView : NSView
@property (nonatomic, copy) id identifier;
@property (nonatomic) NSInteger reusePreparations;
- (void)prepareForReuse;
@end
@implementation PearsTableReusableCellView
- (void)prepareForReuse { self.reusePreparations++; }
@end

int main(void)
{
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 80)];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"name"];
    column.width = 100.0;
    [table addTableColumn:column];
    PearsTableBatchDelegate *delegate = [[PearsTableBatchDelegate alloc] init];
    table.delegate = delegate;
    column.width = 180.0;
    if (column.width != 140.0 || delegate.resizeCalls != 1)
        return 1;
    NSTableCellView *cell = [[NSTableCellView alloc]
        initWithFrame:NSMakeRect(0, 0, 1, 1)];
    [table setFrameSize:NSMakeSize(250, 80)];
    [table _synchronizeCellView:cell column:0 row:0];
    if (cell.frame.size.width != 140.0)
        return 2;

    NSTableHeaderCell *header = column.headerCell;
    [header _setSortable:1 showSortIndicator:1 ascending:1 priority:0
        highlightForSort:1];
    if (![header _shouldLeaveSpaceForSortIndicator] ||
        ![header _shouldShowHighlightForSort])
        return 3;

    PearsTableBatchEvent *event = [[PearsTableBatchEvent alloc] init];
    event.location = NSMakePoint(20, 5);
    [table mouseUp:(NSEvent *)event];
    if (delegate.clickCalls != 1)
        return 4;

    PearsTableReusableCellView *reusable =
        [[PearsTableReusableCellView alloc] initWithFrame:NSZeroRect];
    reusable.identifier = @"batch-cell";
    [table recycleView:reusable];
    if (reusable.reusePreparations != 1 ||
        [table makeViewWithIdentifier:@"batch-cell" owner:nil] != reusable)
        return 5;
    return 0;
}
