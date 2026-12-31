// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowserTableColumnViewController.h>
#import <AppKit/NSBrowserTableView.h>
#import <AppKit/NSTableView.h>

@implementation _NSBrowserTableColumnViewController
- (instancetype)init {
    if ((self = [super init])) { _selectedItems = [NSMutableArray array]; _selectedIndexes = [NSIndexSet indexSet]; }
    return self;
}
- (NSArray *)selectedItems { return [_selectedItems copy] ?: @[]; }
- (NSIndexSet *)selectionIndexes { return _selectedIndexes ?: [NSIndexSet indexSet]; }
- (void)setSelectionIndexes:(NSIndexSet *)indexes {
    _selectedIndexes = [indexes copy] ?: [NSIndexSet indexSet];
    NSTableView *table = (NSTableView *)self.view;
    if ([table isKindOfClass:[NSTableView class]]) [table selectRowIndexes:_selectedIndexes byExtendingSelection:NO];
}
- (double)rowHeight {
    NSTableView *table = (NSTableView *)self.view;
    return [table isKindOfClass:[NSTableView class]] ? table.rowHeight : 0.0;
}
- (void)setRowHeight:(double)height {
    NSTableView *table = (NSTableView *)self.view;
    if (height > 0.0 && [table isKindOfClass:[NSTableView class]]) [table setRowHeight:height];
}
- (void)reloadData {
    NSTableView *table = (NSTableView *)self.view;
    if ([table isKindOfClass:[NSTableView class]]) [table reloadData];
}
- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
    (void)tableView;
    return (NSInteger)self.numberOfRows;
}
- (id)tableView:(NSTableView *)tableView objectValueForTableColumn:(NSTableColumn *)column row:(NSInteger)row {
    (void)tableView; (void)column;
    return row >= 0 ? [self childItemAtIndex:row] : nil;
}
- (void)tableViewSelectionDidChange:(NSNotification *)notification {
    (void)notification;
    NSTableView *table = (NSTableView *)self.view;
    _selectedIndexes = table.selectedRowIndexes.copy ?: [NSIndexSet indexSet];
    NSMutableArray *items = [NSMutableArray arrayWithCapacity:_selectedIndexes.count];
    [_selectedIndexes enumerateIndexesUsingBlock:^(NSUInteger index, BOOL *stop) {
        (void)stop;
        id item = [self childItemAtIndex:(long long)index];
        if (item != nil) [items addObject:item];
    }];
    _selectedItems = items;
}
@end
