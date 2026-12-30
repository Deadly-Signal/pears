// SPDX-License-Identifier: MIT
// Focused regression checks for menu removal and highlighted-item lifecycle.
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>

int main(void)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Removal"];
    NSMenuItem *first = [[NSMenuItem alloc] initWithTitle:@"First"
        action:NULL keyEquivalent:@""];
    NSMenuItem *second = [[NSMenuItem alloc] initWithTitle:@"Second"
        action:NULL keyEquivalent:@""];
    [menu addItem:first];
    [menu addItem:second];
    [menu highlightItem:second];
    [menu removeItem:second];
    if (menu.highlightedItem != nil || second.menu != nil ||
        menu.numberOfItems != 1)
        return 1;

    [menu highlightItem:first];
    [menu removeAllItems];
    if (menu.highlightedItem != nil || first.menu != nil ||
        menu.numberOfItems != 0)
        return 2;
    return 0;
}
