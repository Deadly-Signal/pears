// SPDX-License-Identifier: MIT
#import <AppKit/NSForm.h>
#import <AppKit/NSCell.h>

int main(void)
{
    NSForm *form = [[NSForm alloc] initWithFrame:NSZeroRect];
    NSCell *first = [form addEntry:@"Name"];
    NSCell *last = [form addEntry:@"Value"];
    if (first == nil || last == nil || [form entryAtIndex:0] != first ||
        [form cellAtIndex:0] != first || [form cellOfColumn:0] != first ||
        [form entryAtIndex:2] != nil || form.numberOfRows != 2 ||
        form.numberOfColumns != 1) return 1;

    NSCell *middle = [form insertEntry:@"Middle" atIndex:1];
    if (middle == nil || [form entryAtIndex:1] != middle ||
        [form cellAtIndex:1] != middle || [form entryAtIndex:2] != last ||
        form.numberOfRows != 3) return 1;

    [form setTitle:@"Updated" ofEntry:1];
    [form setTitle:@"Ignored" ofEntry:8];
    if (![middle.title isEqualToString:@"Updated"] ||
        [form insertEntry:@"Invalid" atIndex:-1] != nil ||
        [form insertEntry:@"Invalid" atIndex:9] != nil) return 1;

    [form setEntryWidth:120.5];
    [form setInterlineSpacing:4.25];
    if (form.entryWidth != 120.5 || form.interlineSpacing != 4.25)
        return 1;

    [form removeEntryAtIndex:1];
    [form removeEntryAtIndex:99];
    return [form entryAtIndex:1] == last && form.numberOfRows == 2 &&
        [form indexOfSelectedItem] == -1
        ? 0 : 1;
}
