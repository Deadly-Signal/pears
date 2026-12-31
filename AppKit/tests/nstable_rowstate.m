// SPDX-License-Identifier: MIT
// Verify table row-view group and neighboring selection state synchronization.
#import <AppKit/NSTableRowView.h>
#import <AppKit/NSTableView.h>

@interface PearsRowStateFixture : NSObject <NSTableViewDataSource,
                                             NSTableViewDelegate> {
    NSTableRowView *_rowView;
}
@property (nonatomic, readonly) NSTableRowView *rowView;
@end

@implementation PearsRowStateFixture
- (instancetype)init
{
    self = [super init];
    if (self != nil)
        _rowView = [[NSTableRowView alloc] initWithFrame:NSZeroRect];
    return self;
}
- (NSInteger)numberOfRowsInTableView:(id)tableView
{
    (void)tableView;
    return 3;
}
- (BOOL)tableView:(id)tableView isGroupRow:(NSInteger)row
{
    (void)tableView;
    return row == 1;
}
- (NSTableRowView *)tableView:(id)tableView rowViewForRow:(NSInteger)row
{
    (void)tableView;
    (void)row;
    return _rowView;
}
- (NSTableRowView *)rowView { return _rowView; }
@end

int main(void)
{
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 80.0)];
    PearsRowStateFixture *fixture = [[PearsRowStateFixture alloc] init];
    table.dataSource = fixture;
    table.delegate = fixture;
    table.allowsMultipleSelection = YES;
    [table selectRowIndexes:[NSIndexSet indexSetWithIndexesInRange:
        NSMakeRange(0, 2)] byExtendingSelection:NO];
    NSTableRowView *row = [table rowViewAtRow:1 makeIfNecessary:YES];
    if (row != fixture.rowView || !row.isGroupRowStyle ||
        !row.isPreviousRowSelected || !row.isNextRowSelected)
        return 1;

    [table selectRow:0 byExtendingSelection:NO];
    if (row.isPreviousRowSelected || row.isNextRowSelected)
        return 2;
    return 0;
}
