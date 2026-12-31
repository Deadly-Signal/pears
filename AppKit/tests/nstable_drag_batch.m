// SPDX-License-Identifier: MIT
// Focused table/outline selection and drag destination lifecycle checks.
#import <AppKit/NSTableView.h>
#import <AppKit/NSOutlineView.h>

@interface PearsDragTableSource : NSObject <NSTableViewDataSource> {
    NSInteger _validations;
    NSInteger _acceptances;
}
@property (nonatomic, readonly) NSInteger validations;
@property (nonatomic, readonly) NSInteger acceptances;
@end

@implementation PearsDragTableSource
- (NSInteger)numberOfRowsInTableView:(id)table { (void)table; return 5; }
- (BOOL)tableView:(id)table validateDrop:(id)info
     proposedRow:(NSInteger)row
    proposedDropOperation:(unsigned long long *)operation
{
    (void)table; (void)info;
    _validations++;
    if (operation != NULL)
        *operation = 1;
    return row >= 0 && row <= 5;
}
- (BOOL)tableView:(id)table acceptDrop:(id)info row:(NSInteger)row
    dropOperation:(unsigned long long)operation
{
    (void)table; (void)info; (void)operation;
    _acceptances++;
    return row == 2;
}
- (NSInteger)validations { return _validations; }
- (NSInteger)acceptances { return _acceptances; }
@end

@interface PearsDragInfo : NSObject
@property NSPoint draggingLocation;
@property unsigned long long draggingSourceOperationMask;
@end
@implementation PearsDragInfo
@end

@interface PearsDragDestination : NSObject <NSTableViewDelegate> {
    NSInteger _validations;
    NSInteger _acceptances;
}
@property (nonatomic, readonly) NSInteger validations;
@property (nonatomic, readonly) NSInteger acceptances;
@end
@implementation PearsDragDestination
- (BOOL)tableView:(id)table validateDrop:(id)info
     proposedRow:(NSInteger)row
    proposedDropOperation:(unsigned long long *)operation
{
    (void)table;
    (void)info;
    _validations++;
    if (operation != NULL)
        *operation = 2;
    return row == 2;
}
- (BOOL)tableView:(id)table acceptDrop:(id)info row:(NSInteger)row
    dropOperation:(unsigned long long)operation
{
    (void)table;
    (void)info;
    _acceptances++;
    return row == 2 && operation == 2;
}
- (NSInteger)validations { return _validations; }
- (NSInteger)acceptances { return _acceptances; }
@end

@interface PearsDragRowsOnly : NSObject <NSTableViewDataSource>
@end
@implementation PearsDragRowsOnly
- (NSInteger)numberOfRowsInTableView:(id)table { (void)table; return 5; }
@end

int main(void)
{
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 100)];
    PearsDragTableSource *source = [[PearsDragTableSource alloc] init];
    table.dataSource = source;
    table.allowsMultipleSelection = YES;
    [table selectRowIndexes:[NSIndexSet indexSetWithIndex:1]
        byExtendingSelection:NO];
    [table selectRowIndexes:[NSIndexSet indexSetWithIndexesInRange:
        NSMakeRange(1, 3)] byExtendingSelection:NO];
    if (table.selectedRowIndexes.count != 3 ||
        ![table.selectedRowIndexes containsIndex:3])
        return 1;

    PearsDragInfo *info = [[PearsDragInfo alloc] init];
    info.draggingLocation = NSMakePoint(3, 38);
    info.draggingSourceOperationMask = 2;
    if ([table draggingEntered:info] != 2 || table.dropRow != 2 ||
        source.validations != 1 || ![table prepareForDragOperation:info] ||
        ![table performDragOperation:info] || source.acceptances != 1 ||
        table.dropRow != -1)
        return 2;
    [table setDropRow:3 dropOperation:1];
    [table draggingExited:info];
    if (table.dropRow != -1)
        return 3;
    PearsDragDestination *destination = [[PearsDragDestination alloc] init];
    PearsDragRowsOnly *rowsOnly = [[PearsDragRowsOnly alloc] init];
    table.dataSource = rowsOnly;
    table.delegate = destination;
    if ([table draggingEntered:info] != 2 || table.dropRow != 2 ||
        destination.validations != 1 ||
        ![table performDragOperation:info] || destination.acceptances != 1)
        return 5;

    NSOutlineView *outline = [[NSOutlineView alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 100)];
    [outline setDropItem:@"parent" dropChildIndex:0];
    if ([outline rowForItem:@"parent"] != -1)
        return 4;
    [outline setDropItem:nil dropChildIndex:-1];
    return 0;
}
