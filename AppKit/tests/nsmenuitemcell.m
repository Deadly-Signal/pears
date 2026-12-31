// SPDX-License-Identifier: MIT
// Checks menu-item synchronization and sizing for the helper cell.
#import <AppKit/NSMenuItemCell.h>
#import <AppKit/NSMenuItem.h>

int main(void)
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:@"Open"
        action:NULL keyEquivalent:@"o"];
    item.image = nil;
    NSMenuItemCell *cell = [[NSMenuItemCell alloc] init];
    cell.menuItem = item;
    if (cell.menuItem != item || !cell.needsSizing ||
        cell.titleWidth <= 0.0 || cell.keyEquivalentWidth <= 0.0 ||
        cell.cellSize.width <= cell.titleWidth)
        return 1;
    cell.needsSizing = 0;
    cell.needsDisplay = 0;
    if (cell.needsSizing || cell.needsDisplay)
        return 2;
    return 0;
}
