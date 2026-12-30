// SPDX-License-Identifier: MIT
// Focused data-source, column-cell, and delegate selection behavior checks.
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSCell.h>

@interface PearsTableFixture : NSObject <NSTableViewDataSource, NSTableViewDelegate> {
    NSInteger _selectionChanges;
    NSCell *_fixtureCell;
}
@property (nonatomic, readonly) NSInteger selectionChanges;
- (instancetype)initWithCell:(NSCell *)cell;
@end

@implementation PearsTableFixture
- (instancetype)initWithCell:(NSCell *)cell
{
    self = [super init];
    if (self != nil)
        _fixtureCell = cell;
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
@end

int main(void)
{
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 120.0)];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"value"];
    NSCell *cell = [[NSCell alloc] initTextCell:@""];
    PearsTableFixture *fixture = [[PearsTableFixture alloc] initWithCell:cell];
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
