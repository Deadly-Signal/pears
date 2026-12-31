// SPDX-License-Identifier: MIT
// Verifies live row selection, cell synchronization, material and drop state.
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableCellView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSView.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSTableView (PearsLiveSync)
- (void)_synchronizeCellView:(NSView *)view column:(NSInteger)column
                         row:(NSInteger)row;
@end

@interface NSView (PearsRowLiveHooks)
- (signed char)wantsUpdateLayer;
- (void)updateLayer;
- (void)setFloating:(signed char)value;
- (void)setSelected:(signed char)value;
@end

@interface PearsLiveTableSource : NSObject <NSTableViewDataSource>
@end

@implementation PearsLiveTableSource
- (NSInteger)numberOfRowsInTableView:(id)table { (void)table; return 2; }
- (id)tableView:(id)table objectValueForTableColumn:(id)column row:(NSInteger)row
{
    (void)table;
    (void)column;
    return row == 0 ? @"first" : @"second";
}
@end

int main(void)
{
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0, 0, 200, 48)];
    PearsLiveTableSource *source = [[PearsLiveTableSource alloc] init];
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"value"];
    [table addTableColumn:column];
    table.dataSource = source;
    [table reloadData];

    NSTableCellView *cell = [[NSTableCellView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 24)];
    [cell setObjectValue:@"first"];
    [table _synchronizeCellView:cell column:0 row:1];
    if (![cell.objectValue isEqual:@"second"])
        return 1;

    id row = [[NSClassFromString(@"NSTableRowView") alloc]
        initWithFrame:NSMakeRect(0, 0, 200, 24)];
    [row setFloating:YES];
    [row setSelected:YES];
    [row updateLayer];
    if (![row wantsUpdateLayer])
        return 2;

    [table selectRow:1 byExtendingSelection:NO];
    [table setDropRow:1 dropOperation:1];
    if (table.dropRow != 1 || table.dropOperation != 1)
        return 3;
    [table setDropRow:-1 dropOperation:0];
    [table viewDidChangeEffectiveAppearance];
    [row viewDidChangeEffectiveAppearance];
    return table.dropRow != -1;
}
