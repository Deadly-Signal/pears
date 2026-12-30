// SPDX-License-Identifier: MIT
// Focused data-source, column-cell, and delegate selection behavior checks.
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSView.h>

@interface PearsTableFixture : NSObject <NSTableViewDataSource, NSTableViewDelegate> {
    NSInteger _selectionChanges;
    NSCell *_fixtureCell;
    NSView *_fixtureView;
    NSInteger _viewRequests;
}
@property (nonatomic, readonly) NSInteger selectionChanges;
@property (nonatomic, readonly) NSInteger viewRequests;
- (instancetype)initWithCell:(NSCell *)cell;
- (instancetype)initWithCell:(NSCell *)cell view:(NSView *)view;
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
- (NSInteger)viewRequests { return _viewRequests; }
@end

int main(void)
{
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 120.0)];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"value"];
    NSCell *cell = [[NSCell alloc] initTextCell:@""];
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 20.0)];
    PearsTableFixture *fixture = [[PearsTableFixture alloc] initWithCell:cell
        view:view];
    [table addTableColumn:column];
    table.dataSource = fixture;
    table.delegate = fixture;

    NSCell *prepared = [table preparedCellAtColumn:0 row:1];
    if (table.numberOfRows != 4 || prepared != cell ||
        ![prepared.stringValue isEqualToString:@"item-1"] ||
        [table objectValueForTableColumn:column row:4] != nil ||
        [table preparedCellAtColumn:-1 row:0] != nil ||
        [table preparedCellAtColumn:1 row:0] != nil)
        return 1;
    if ([table viewAtColumn:0 row:1 makeIfNecessary:NO] != nil ||
        [table viewAtColumn:0 row:1 makeIfNecessary:YES] != view ||
        [table viewAtColumn:0 row:1 makeIfNecessary:YES] != view ||
        fixture.viewRequests != 1 ||
        [table makeViewForTableColumn:column row:4] != nil ||
        [table makeViewWithIdentifier:@"unused" owner:fixture] != nil)
        return 4;
    [table reloadData];
    if ([table viewAtColumn:0 row:1 makeIfNecessary:NO] != nil)
        return 5;

    table.allowsMultipleSelection = YES;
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
    return 0;
}
