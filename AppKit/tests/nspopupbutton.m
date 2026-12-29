// SPDX-License-Identifier: MIT
// Fixture covers menu-backed selection only. Native popup drawing, tracking,
// keyboard navigation, item validation, and pulls-down presentation are unsupported.
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSPopUpButton *popup = [[NSPopUpButton alloc] initWithFrame:NSZeroRect];
    [popup addItemsWithTitles:@[@"First", @"Second", @"Third"]];
    if (popup.numberOfItems != 3 || popup.indexOfSelectedItem != 0 ||
        ![popup.titleOfSelectedItem isEqualToString:@"First"] ||
        ![[popup itemTitleAtIndex:1] isEqualToString:@"Second"])
        return 1;

    [popup selectItemAtIndex:2];
    popup.selectedItem.tag = 73;
    if (popup.indexOfSelectedItem != 2 || popup.selectedTag != 73 ||
        ![popup.title isEqualToString:@"Third"] ||
        ![popup selectItemWithTag:73])
        return 2;

    NSMenu *replacement = [[NSMenu alloc] initWithTitle:@"Replacement"];
    NSMenuItem *only = [replacement addItemWithTitle:@"Only"
                                               action:NULL
                                        keyEquivalent:@""];
    popup.menu = replacement;
    [popup selectItem:only];
    if (popup.selectedItem != only || popup.numberOfItems != 1 ||
        ![popup.itemTitles isEqual:@[@"Only"]])
        return 3;
    [popup removeAllItems];
    return popup.numberOfItems == 0 && popup.selectedItem == nil &&
           [popup.title isEqualToString:@""] ? 0 : 4;
}
