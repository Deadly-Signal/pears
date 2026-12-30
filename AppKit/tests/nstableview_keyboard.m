// SPDX-License-Identifier: MIT
// Check normalized NSIndexSet selection and keyboard row navigation.
#import <AppKit/NSTableView.h>
#import <AppKit/NSEvent.h>

@interface NSEvent (PearsTableKeyboardFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
                           deltaX:(double)deltaX deltaY:(double)deltaY
                          precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
@end

@interface PearsTableRows : NSObject <NSTableViewDataSource>
@end

@implementation PearsTableRows
- (NSInteger)numberOfRowsInTableView:(id)tableView
{
    (void)tableView;
    return 5;
}
@end

static void SendTableKey(NSTableView *table, unsigned short keyCode,
                         NSEventModifierFlags flags)
{
    NSEvent *event = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
        keyCode:keyCode location:NSZeroPoint button:0 deltaX:0.0 deltaY:0.0
        precise:NO modifierFlags:flags];
    [table keyDown:event];
}

int main(void)
{
    NSTableView *table = [[NSTableView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 120.0)];
    PearsTableRows *rows = [[PearsTableRows alloc] init];
    table.dataSource = rows;
    if (table.numberOfRows != 5 || table.selectedRow != -1)
        return 1;

    table.allowsMultipleSelection = YES;
    [table selectRowIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(1, 3)]
        byExtendingSelection:NO];
    if (table.selectedRow != 1 || table.selectedRowIndexes.count != 3 ||
        ![table.selectedRowIndexes containsIndex:3])
        return 2;

    table.allowsMultipleSelection = NO;
    if (table.selectedRowIndexes.count != 1 || table.selectedRow != 1)
        return 3;
    table.allowsEmptySelection = YES;
    [table selectRowIndexes:[NSIndexSet indexSetWithIndex:12]
        byExtendingSelection:NO];
    if (table.selectedRowIndexes.count != 0)
        return 4;
    table.allowsEmptySelection = NO;
    [table selectRowIndexes:[NSIndexSet indexSet] byExtendingSelection:NO];
    if (table.selectedRow != 0)
        return 5;

    SendTableKey(table, 125, 0); // Down
    if (table.selectedRow != 1)
        return 6;
    SendTableKey(table, 126, 0); // Up
    if (table.selectedRow != 0)
        return 7;
    SendTableKey(table, 119, 0); // End
    if (table.selectedRow != 4)
        return 8;

    table.allowsMultipleSelection = YES;
    SendTableKey(table, 126, NSEventModifierFlagShift);
    if (table.selectedRowIndexes.count != 2 ||
        ![table.selectedRowIndexes containsIndex:3] ||
        ![table.selectedRowIndexes containsIndex:4])
        return 9;
    SendTableKey(table, 126, NSEventModifierFlagShift);
    if (table.selectedRowIndexes.count != 3 ||
        ![table.selectedRowIndexes containsIndex:2] ||
        ![table.selectedRowIndexes containsIndex:4])
        return 10;
    SendTableKey(table, 125, NSEventModifierFlagShift);
    if (table.selectedRowIndexes.count != 2 ||
        ![table.selectedRowIndexes containsIndex:3] ||
        ![table.selectedRowIndexes containsIndex:4])
        return 11;
    SendTableKey(table, 115, 0); // Home
    if (table.selectedRow != 0 || table.selectedRowIndexes.count != 1)
        return 12;
    return 0;
}
