// SPDX-License-Identifier: MIT
// Finder-facing menu item subtitle and menu itemArray setter checks.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <Foundation/NSMutableArray.h>

int main(void)
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:@"View"
        action:NULL keyEquivalent:@""];
    NSMutableString *subtitle = [NSMutableString stringWithString:@"Arrange"];
    item.subtitle = subtitle;
    [subtitle appendString:@" later"];
    if (![item.subtitle isEqualToString:@"Arrange"])
        return 1;
    item.subtitle = nil;
    if (item.subtitle != nil)
        return 2;

    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Finder"];
    NSMenuItem *first = [[NSMenuItem alloc] initWithTitle:@"First"
        action:NULL keyEquivalent:@""];
    NSMenuItem *second = [[NSMenuItem alloc] initWithTitle:@"Second"
        action:NULL keyEquivalent:@""];
    NSMutableArray *items = [NSMutableArray arrayWithObjects:first, second, nil];
    menu.itemArray = items;
    [items removeAllObjects];
    if (menu.numberOfItems != 2 || menu.itemArray[0] != first ||
        menu.itemArray[1] != second || first.menu != menu || second.menu != menu)
        return 3;

    NSArray *beforeInvalidAssignment = menu.itemArray;
    menu.itemArray = @[first, first];
    if (menu.itemArray != beforeInvalidAssignment || first.menu != menu ||
        second.menu != menu)
        return 4;
    menu.itemArray = @[second];
    if (menu.numberOfItems != 1 || menu.itemArray[0] != second ||
        second.menu != menu || first.menu != nil)
        return 5;
    return 0;
}
