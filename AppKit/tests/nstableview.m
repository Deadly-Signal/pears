// SPDX-License-Identifier: MIT
// Focused data-source, column-cell, and delegate selection behavior checks.
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSView.h>
#import <AppKit/NSTableCellView.h>
#import <objc/runtime.h>
#include <math.h>

@interface NSTableView (PearsReuseTesting)
- (void)recycleView:(NSView *)view;
@end

@interface PearsTableFixture : NSObject <NSTableViewDataSource, NSTableViewDelegate> {
    NSInteger _selectionChanges;
    NSCell *_fixtureCell;
    NSView *_fixtureView;
    NSView *_reuseView;
    NSInteger _viewRequests;
}
@property (nonatomic, readonly) NSInteger selectionChanges;
@property (nonatomic, readonly) NSInteger viewRequests;
- (instancetype)initWithCell:(NSCell *)cell;
- (instancetype)initWithCell:(NSCell *)cell view:(NSView *)view;
- (NSView *)reuseView;
@end

@interface PearsTableFixtureNib : NSObject
@property (nonatomic, retain) NSView *view;
- (BOOL)instantiateWithOwner:(id)owner topLevelObjects:(NSArray **)objects;
@end
@implementation PearsTableFixtureNib
- (BOOL)instantiateWithOwner:(id)owner topLevelObjects:(NSArray **)objects
{
    (void)owner;
    if (objects != NULL)
        *objects = self.view == nil ? @[] : @[self.view];
    return self.view != nil;
}
@end

@implementation PearsTableFixture
- (instancetype)initWithCell:(NSCell *)cell
{
    return [self initWithCell:cell view:nil];
}
- (instancetype)initWithCell:(NSCell *)cell view:(NSView *)view
{
    self = [super init];
    if (self != nil) {
        _fixtureCell = cell;
        _fixtureView = view;
        _reuseView = [[NSView alloc] initWithFrame:NSZeroRect];
    }
    return self;
}
- (NSInteger)numberOfRowsInTableView:(id)tableView
{
    (void)tableView;
    return 4;
}
- (id)tableView:(id)tableView objectValueForTableColumn:(NSTableColumn *)column
            row:(NSInteger)row
{
    (void)tableView;
    (void)column;
    return [NSString stringWithFormat:@"item-%ld", (long)row];
}
- (BOOL)tableView:(id)tableView shouldSelectRow:(NSInteger)row
{
    (void)tableView;
    return row != 2;
}
- (NSCell *)tableView:(id)tableView dataCellForTableColumn:(NSTableColumn *)column
                  row:(NSInteger)row
{
    (void)tableView;
    (void)column;
    (void)row;
    return _fixtureCell;
}
- (NSIndexSet *)tableView:(id)tableView
    selectionIndexesForProposedSelection:(NSIndexSet *)proposed
{
    (void)tableView;
    NSMutableIndexSet *filtered = [proposed mutableCopy];
    [filtered removeIndex:3];
    return filtered;
}
- (void)tableViewSelectionDidChange:(id)notification
{
    (void)notification;
    _selectionChanges++;
}
- (NSInteger)selectionChanges { return _selectionChanges; }
- (NSView *)tableView:(id)tableView viewForTableColumn:(NSTableColumn *)column
                  row:(NSInteger)row
{
    (void)tableView;
    (void)column;
    (void)row;
    _viewRequests++;
    return _fixtureView;
}
- (double)tableView:(id)tableView heightOfRow:(NSInteger)row
{
    (void)tableView;
    return row == 1 ? 31.5 : 22.0;
}
- (NSInteger)viewRequests { return _viewRequests; }
- (NSView *)reuseView { return _reuseView; }
@end

int main(void)
{
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 120.0)];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"value"];
    NSCell *cell = [[NSCell alloc] initTextCell:@""];
    NSTableCellView *view = [[NSTableCellView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 20.0)];
    PearsTableFixture *fixture = [[PearsTableFixture alloc] initWithCell:cell
        view:view];
    [table addTableColumn:column];
    NSTableColumn *otherColumn =
        [[NSTableColumn alloc] initWithIdentifier:@"other"];
    [table addTableColumn:otherColumn];
    [table addTableColumn:otherColumn];
    if (table.numberOfColumns != 2 || [table columnWithIdentifier:@"value"] != 0 ||
        [table columnWithIdentifier:@"other"] != 1 ||
        [table tableColumnWithIdentifier:@"value"] != column ||
        [table columnWithIdentifier:@"missing"] != -1 ||
        [table tableColumnWithIdentifier:@"missing"] != nil ||
        column.tableView != table || otherColumn.tableView != table)
        return 14;
    [table removeTableColumn:otherColumn];
    if (table.numberOfColumns != 1 || otherColumn.tableView != nil ||
        [table tableColumnWithIdentifier:@"other"] != nil)
        return 15;
    table.dataSource = fixture;
    table.delegate = fixture;

    NSCell *prepared = [table preparedCellAtColumn:0 row:1];
    if (table.numberOfRows != 4 || prepared != cell ||
        ![prepared.stringValue isEqualToString:@"item-1"] ||
        [table objectValueForTableColumn:column row:4] != nil ||
        [table preparedCellAtColumn:-1 row:0] != nil ||
        [table preparedCellAtColumn:1 row:0] != nil)
        return 1;
    table.rowHeight = 19.0;
    if ([table heightOfRow:1] != 31.5 || [table heightOfRow:0] != 22.0 ||
        [table heightOfRow:4] != 0.0)
        return 6;
    NSRect firstRow = [table rectOfRow:0];
    NSRect secondRow = [table rectOfRow:1];
    NSRect firstColumn = [table rectOfColumn:0];
    if (firstRow.origin.y != 0.0 || firstRow.size.height != 22.0 ||
        secondRow.origin.y != 24.0 || secondRow.size.height != 31.5 ||
        [table rowsInRect:NSMakeRect(0.0, 24.0, 240.0, 31.5)].location != 1 ||
        [table rowsInRect:NSMakeRect(0.0, 200.0, 240.0, 10.0)].length != 0 ||
        [table rowAtPoint:NSMakePoint(1.0, 24.0)] != 1 ||
        [table rowAtPoint:NSMakePoint(1.0, 22.5)] != -1 ||
        [table rowAtPoint:NSMakePoint(1.0, 55.0)] != -1 ||
        [table rowsInRect:NSMakeRect(0.0, 24.0, 20.0, 40.0)].length != 2 ||
        [table columnAtPoint:NSMakePoint(firstColumn.size.width / 2.0, 1.0)] != 0 ||
        [table columnAtPoint:NSMakePoint(firstColumn.size.width + 1.0, 1.0)] != -1 ||
        !NSEqualRects([table rectOfRow:4], NSZeroRect) ||
        !NSEqualRects([table rectOfColumn:-1], NSZeroRect))
        return 13;
    if (table.gridStyleMask != 0 ||
        !NSEqualSizes(table.intercellSpacing, NSMakeSize(3.0, 2.0)) ||
        table.usesAlternatingRowBackgroundColors)
        return 9;
    table.gridStyleMask = 0x2f;
    table.intercellSpacing = NSMakeSize(8.5, 4.25);
    if ([table rectOfRow:1].origin.y != 26.25 ||
        [table rowAtPoint:NSMakePoint(1.0, 26.25)] != 1)
        return 18;
    table.usesAlternatingRowBackgroundColors = YES;
    if (table.gridStyleMask != 0x0f ||
        !NSEqualSizes(table.intercellSpacing, NSMakeSize(8.5, 4.25)) ||
        !table.usesAlternatingRowBackgroundColors)
        return 10;
    table.intercellSpacing = NSMakeSize(-1.0, INFINITY);
    if (!NSEqualSizes(table.intercellSpacing, NSZeroSize))
        return 11;
    if ([table rectOfRow:1].origin.y != 22.0 ||
        [table rowAtPoint:NSMakePoint(1.0, 22.0)] != 1)
        return 19;
    table.usesAlternatingRowBackgroundColors = NO;
    if (table.usesAlternatingRowBackgroundColors)
        return 12;
    if ([table viewAtColumn:0 row:1 makeIfNecessary:NO] != nil ||
        [table viewAtColumn:0 row:1 makeIfNecessary:YES] != view ||
        [table viewAtColumn:0 row:1 makeIfNecessary:YES] != view ||
        fixture.viewRequests != 1 ||
        [table makeViewForTableColumn:column row:4] != nil ||
        [table makeViewWithIdentifier:@"unused" owner:fixture] != nil)
        return 4;
    PearsTableFixtureNib *nib = [[PearsTableFixtureNib alloc] init];
    nib.view = [[NSView alloc] initWithFrame:NSZeroRect];
    [table registerNib:nib forIdentifier:@"nib-cell"];
    if ([table makeViewWithIdentifier:@"nib-cell" owner:fixture] != nib.view)
        return 23;
    [table registerNib:nil forIdentifier:@"nib-cell"];
    if ([table makeViewWithIdentifier:@"nib-cell" owner:fixture] != nil)
        return 24;
    objc_setAssociatedObject(fixture.reuseView, @selector(identifier),
        @"row-cell", OBJC_ASSOCIATION_COPY_NONATOMIC);
    [table recycleView:fixture.reuseView];
    if ([table makeViewWithIdentifier:@"row-cell" owner:fixture] !=
            fixture.reuseView ||
        [table makeViewWithIdentifier:@"row-cell" owner:fixture] != nil)
        return 20;
    [table recycleView:fixture.reuseView];
    [table recycleView:fixture.reuseView];
    if ([table makeViewWithIdentifier:@"row-cell" owner:fixture] !=
            fixture.reuseView)
        return 21;
    table.rowHeight = 23.0;
    if ([table viewAtColumn:0 row:1 makeIfNecessary:NO] != nil ||
        [table viewAtColumn:0 row:1 makeIfNecessary:YES] != view ||
        fixture.viewRequests != 2 ||
        [table rectOfRow:2].origin.y != 58.5)
        return 16;
    table.rowHeight = 23.0;
    if ([table viewAtColumn:0 row:1 makeIfNecessary:NO] != view ||
        fixture.viewRequests != 2)
        return 17;
    [table reloadData];
    if ([table viewAtColumn:0 row:1 makeIfNecessary:NO] != nil)
        return 5;

    table.allowsMultipleSelection = YES;
    // A cached cell view must track selection even though no row view was
    // requested for that row.
    [table viewAtColumn:0 row:0 makeIfNecessary:YES];
    [table selectRow:0 byExtendingSelection:NO];
    if (view.backgroundStyle == 0)
        return 25;
    [table deselectRow:0];
    if (view.backgroundStyle != 0)
        return 26;
    [table selectAll:nil];
    if (table.selectedRowIndexes.count != 2 ||
        ![table.selectedRowIndexes containsIndex:0] ||
        ![table.selectedRowIndexes containsIndex:1])
        return 22;
    [table selectRowIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, 4)]
        byExtendingSelection:NO];
    if (table.selectedRowIndexes.count != 2 ||
        ![table.selectedRowIndexes containsIndex:0] ||
        ![table.selectedRowIndexes containsIndex:1] ||
        fixture.selectionChanges != 1)
        return 2;
    [table selectRowIndexes:[NSIndexSet indexSetWithIndex:1]
        byExtendingSelection:NO];
    if (fixture.selectionChanges != 1)
        return 3;
    table.allowsMultipleSelection = NO;
    [table selectRow:1 byExtendingSelection:YES];
    if (table.selectedRowIndexes.count != 1 ||
        ![table.selectedRowIndexes containsIndex:1] ||
        fixture.selectionChanges != 3)
        return 7;
    table.allowsEmptySelection = NO;
    [table deselectRow:1];
    if (![table.selectedRowIndexes containsIndex:1] ||
        fixture.selectionChanges != 3)
        return 8;
    return 0;
}
