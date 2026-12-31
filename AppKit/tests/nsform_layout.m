// SPDX-License-Identifier: MIT
// Cross-build/link fixture for NSForm entry layout and propagation.
#import <AppKit/NSForm.h>
#import <AppKit/NSFormCell.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSFont.h>

int main(void)
{
    NSForm *form = [[NSForm alloc] initWithFrame:NSMakeRect(5.0, 7.0, 180.0, 90.0)];
    if (form == nil || form.numberOfRows != 0)
        return 1;

    NSCell *first = [form addEntry:@"Name"];
    NSCell *second = [form addEntry:@"Email"];
    if (first == nil || second == nil || ![first isKindOfClass:[NSFormCell class]] ||
        form.numberOfRows != 2 ||
        [form entryAtIndex:0] != first || [form entryAtIndex:1] != second ||
        ![first.title isEqualToString:@"Name"])
        return 2;

    [form setTitle:@"Full Name" ofEntry:1];
    if (![second.title isEqualToString:@"Full Name"])
        return 3;
    if ([form indexOfCellWithTag:42] != -1)
        return 4;

    [form setEntryWidth:160.0];
    [form setInterlineSpacing:4.0];
    [form setPreferredTextFieldWidth:140.0];
    if (form.entryWidth != 160.0 || form.interlineSpacing != 4.0 ||
        form.preferredTextFieldWidth != 140.0)
        return 5;

    [form setFont:[NSFont systemFontOfSize:15.0]];
    [form setTextAlignment:2];
    [form setTitleAlignment:1];
    [form setBezeled:YES];
    [form setBordered:YES];
    if (first.font.pointSize != 15.0 || first.alignment != 2 ||
        form.textAlignment != 2 || form.titleAlignment != 1 ||
        !first.isBezeled || !first.isBordered)
        return 6;
    [form setTitleAlignment:0];
    if (first.alignment != 2 || form.titleAlignment != 0)
        return 12;

    NSCell *inserted = [form insertEntry:@"Phone" atIndex:1];
    if (inserted == nil || form.numberOfRows != 3 ||
        [form entryAtIndex:1] != inserted ||
        [form entryAtIndex:2] != second)
        return 7;

    [form selectTextAtIndex:2];
    if (form.selectedRow != 2 || form.indexOfSelectedItem != 2 ||
        form.selectedCell != second)
        return 8;

    [form removeEntryAtIndex:1];
    if (form.numberOfRows != 2 || [form entryAtIndex:1] != second)
        return 9;
    [form sizeToFit];
    if (form.frame.size.height <= 0.0 || form.cellSize.height <= 0.0)
        return 10;
    if ([form cellOfColumn:1] != nil ||
        [form cellOfColumn:0] != first)
        return 11;
    return 0;
}
