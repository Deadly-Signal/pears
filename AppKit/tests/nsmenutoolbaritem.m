// SPDX-License-Identifier: MIT
// Focused ownership and menu-state checks for NSMenuToolbarItem.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSMenuToolbarItem.h>
#import <Foundation/NSAutoreleasePool.h>

int main(void)
{
    NSMenuToolbarItem *item =
        [[NSMenuToolbarItem alloc] initWithItemIdentifier:@"menu-item"];
    __weak NSMenu *weakMenu = nil;
    @autoreleasepool {
        NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Actions"];
        weakMenu = menu;
        item.menu = menu;
    }
    if (weakMenu == nil || item.menu != weakMenu)
        return 8;
    NSMenu *menu = item.menu;

    if (item.menu == nil || !item.showsIndicator)
        return 1;

    item.menu = menu;
    NSMenuItem *representation = item.menuFormRepresentation;
    if (item.menu != menu || representation == nil ||
        representation.menu != menu)
        return 2;

    item.title = @"Open";
    item.target = item;
    item.action = @selector(description);
    representation = item.menuFormRepresentation;
    if (![representation.title isEqualToString:@"Open"] ||
        representation.target != item ||
        representation.action != @selector(description))
        return 3;
    if (item.view == nil)
        return 10;

    item.showsIndicator = 0;
    if (item.showsIndicator)
        return 4;
    item.showsIndicator = -1;
    if (item.showsIndicator != -1)
        return 5;

    item.menu = menu;
    if (item.menu != menu)
        return 6;

    item.menu = nil;
    representation = item.menuFormRepresentation;
    if (item.menu != nil || representation.menu != nil)
        return 7;
    representation = nil;
    menu = nil;
    return weakMenu == nil ? 0 : 9;
}
