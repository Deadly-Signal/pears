// SPDX-License-Identifier: MIT
// Focused regression coverage for form title metrics and combo popup model.
#import <AppKit/NSForm.h>
#import <AppKit/NSComboBox.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSFont.h>
#import <AppKit/NSTableView.h>

int main(void)
{
    NSForm *form = [[NSForm alloc] initWithFrame:NSMakeRect(0.0, 0.0, 240.0, 80.0)];
    NSCell *entry = [form addEntry:@"Account"];
    [form setTitleFont:[NSFont systemFontOfSize:16.0]];
    [form setPreferredTextFieldWidth:150.0];
    [form setTitle:@"Account identifier" ofEntry:0];
    if (entry == nil || form.cellSize.height < 20.0 ||
        form.cellSize.width < 150.0 ||
        ![entry.title isEqualToString:@"Account identifier"])
        return 1;

    NSComboBox *box = [[NSComboBox alloc] initWithFrame:NSMakeRect(0.0, 0.0, 180.0, 24.0)];
    [box addItemsWithObjectValues:@[@"First", @"Second", @"Third"]];
    box.numberOfVisibleItems = 2;
    box.hasVerticalScroller = 1;
    [box mouseDown:nil];
    [box scrollItemAtIndexToVisible:2];
    if ([box numberOfRowsInTableView:nil] != 3)
        return 2;
    [box selectItemAtIndex:1];
    if (box.indexOfSelectedItem != 1 ||
        ![box.objectValueOfSelectedItem isEqual:@"Second"])
        return 3;
    [box removeAllItems];
    return box.numberOfItems == 0 && box.indexOfSelectedItem == -1 ? 0 : 4;
}
