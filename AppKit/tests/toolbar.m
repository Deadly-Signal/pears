// SPDX-License-Identifier: MIT
// Cross-check toolbar ownership, item state, and group selection behavior.
#import <AppKit/NSToolbar.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"main"];
    [toolbar insertItemWithItemIdentifier:@"back" atIndex:0];
    [toolbar insertItemWithItemIdentifier:@"search" atIndex:1];
    NSToolbarItem *item = [toolbar.items objectAtIndex:0];
    item.title = @"Back";
    item.label = @"Go back";
    item.paletteLabel = @"Back";
    item.toolTip = @"Previous location";
    item.tag = 7;
    item.enabled = NO;
    if (toolbar.items.count != 2 || toolbar.itemIdentifiers.count != 2 ||
        item.toolbar != toolbar || item.tag != 7 || item.enabled ||
        ![item.title isEqualToString:@"Back"] ||
        ![item.label isEqualToString:@"Go back"] ||
        ![item.toolTip isEqualToString:@"Previous location"])
        return 1;

    NSToolbarItemGroup *group = [[NSToolbarItemGroup alloc] initWithItemIdentifier:@"view"];
    group.subitems = toolbar.items;
    group.selectionMode = 1;
    group.selectedIndex = 1;
    if (group.subitems.count != 2 || group.selectedIndex != 1 ||
        group.selectionMode != 1)
        return 2;
    [toolbar removeItemWithItemIdentifier:@"back"];
    if (toolbar.items.count != 1 ||
        ![[toolbar.itemIdentifiers objectAtIndex:0] isEqualToString:@"search"])
        return 3;
    [toolbar removeItemAtIndex:0];
    return toolbar.items.count == 0 ? 0 : 4;
}
