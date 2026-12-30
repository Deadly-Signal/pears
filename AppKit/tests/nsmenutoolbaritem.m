// SPDX-License-Identifier: MIT
// Focused ownership and menu-state checks for NSMenuToolbarItem.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuToolbarItem.h>

int main(void)
{
    NSMenuToolbarItem *item =
        [[NSMenuToolbarItem alloc] initWithItemIdentifier:@"menu-item"];
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Actions"];

    if (item.menu != nil || !item.showsIndicator)
        return 1;

    item.menu = menu;
    if (item.menu != menu || item.menuFormRepresentation != menu)
        return 2;

    item.menu = menu;
    if (item.menu != menu)
        return 3;

    item.menu = nil;
    return item.menu == nil && item.menuFormRepresentation == nil ? 0 : 4;
}
