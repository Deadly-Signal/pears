// SPDX-License-Identifier: MIT
// Batch regression checks for table row and outline child caching.
#import <AppKit/NSTableView.h>
#import <AppKit/NSOutlineView.h>
#import <AppKit/NSTableColumn.h>

@interface PearsTableBatchSource : NSObject <NSTableViewDataSource> {
    NSInteger _childReads;
}
@property (nonatomic, readonly) NSInteger childReads;
@end

@implementation PearsTableBatchSource
- (NSInteger)numberOfRowsInTableView:(id)tableView
{
    (void)tableView;
    return 3;
}
- (NSInteger)outlineView:(id)view numberOfChildrenOfItem:(id)item
{
    (void)view;
    return item == nil ? 2 : 0;
}
- (id)outlineView:(id)view child:(NSInteger)index ofItem:(id)item
{
    (void)view;
    (void)item;
    _childReads++;
    return [NSString stringWithFormat:@"item-%ld", (long)index];
}
- (NSInteger)childReads { return _childReads; }
@end

int main(void)
{
    NSTableView *table = [[NSTableView alloc] initWithFrame:NSZeroRect];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"value"];
    [table addTableColumn:column];
    PearsTableBatchSource *source = [[PearsTableBatchSource alloc] init];
    table.dataSource = source;
    column.width = 140.0;
    if ([table rectOfColumn:0].size.width != 140.0 ||
        table.numberOfRows != 3)
        return 1;

    NSOutlineView *outline = [[NSOutlineView alloc] initWithFrame:NSZeroRect];
    outline.dataSource = source;
    if (![[outline child:0 ofItem:nil] isEqual:@"item-0"] ||
        ![[outline child:0 ofItem:nil] isEqual:@"item-0"] ||
        source.childReads != 2)
        return 2;
    return 0;
}
