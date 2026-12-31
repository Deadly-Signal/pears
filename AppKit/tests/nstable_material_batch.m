// SPDX-License-Identifier: MIT
// Exercises live table, row and cell layer/material synchronization.
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableCellView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSView.h>
#import <objc/runtime.h>
#import <objc/message.h>

@interface PearsMaterialBatchSource : NSObject <NSTableViewDataSource>
@end

@implementation PearsMaterialBatchSource
- (NSInteger)numberOfRowsInTableView:(id)tableView
{
    (void)tableView;
    return 1;
}
- (id)tableView:(id)tableView objectValueForTableColumn:(NSTableColumn *)column
            row:(NSInteger)row
{
    (void)tableView;
    (void)column;
    return row == 0 ? @"Material" : nil;
}
@end

int main(void)
{
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0, 0, 220, 32)];
    PearsMaterialBatchSource *source = [[PearsMaterialBatchSource alloc] init];
    table.dataSource = source;
    NSTableColumn *column = [[NSTableColumn alloc] initWithIdentifier:@"value"];
    [table addTableColumn:column];
    [table reloadData];
    id row = [[NSClassFromString(@"NSTableRowView") alloc]
        initWithFrame:NSMakeRect(0, 0, 220, 32)];
    ((void (*)(id, SEL, signed char))objc_msgSend)(
        row, sel_registerName("setFloating:"), YES);
    [row viewDidChangeEffectiveAppearance];
    [row updateLayer];
    NSTableCellView *cell = [[NSTableCellView alloc]
        initWithFrame:NSMakeRect(0, 0, 220, 32)];
    [cell setObjectValue:@"Material"];
    cell.backgroundStyle = 1;
    [cell updateLayer];
    [table viewDidChangeEffectiveAppearance];
    return ![(NSView *)row respondsToSelector:
        sel_registerName("wantsUpdateLayer")] ||
        ![cell respondsToSelector:sel_registerName("wantsUpdateLayer")];
}
