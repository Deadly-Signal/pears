// SPDX-License-Identifier: MIT
// Focused legacy menu-view item lookup and selection checks.
#import <AppKit/NSMenuView.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>

int main(void)
{
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Fixture"];
    NSMenuItem *first = [[NSMenuItem alloc] initWithTitle:@"One"
        action:NULL keyEquivalent:@""];
    NSMenuItem *second = [[NSMenuItem alloc] initWithTitle:@"Two"
        action:NULL keyEquivalent:@""];
    [menu addItem:first];
    [menu addItem:second];

    NSMenuView *view = [[NSMenuView alloc] initWithFrame:NSMakeRect(0, 0, 120, 60)
                                                    menu:menu];
    if ([view itemAtIndex:0] != first || [view itemAtIndex:1] != second ||
        [view itemAtIndex:-1] != nil || [view itemAtIndex:2] != nil) {
        return 1;
    }
    if ([view indexOfItemAtPoint:NSMakePoint(5, 5)] != 0 ||
        [view indexOfItemAtPoint:NSMakePoint(5, 30)] != 1 ||
        [view indexOfItemAtPoint:NSMakePoint(140, 30)] != NSNotFound) {
        return 2;
    }
    NSMenuItem *separator = [NSMenuItem separatorItem];
    [menu insertItem:separator atIndex:1];
    [view menuDidChange];
    if ([view indexOfItemAtPoint:NSMakePoint(5, 25)] != NSNotFound ||
        [view itemAtIndex:1] != separator) {
        return 5;
    }
    view.horizontal = YES;
    if ([view indexOfItemAtPoint:NSMakePoint(25, 5)] != 2 ||
        [view indexOfItemAtPoint:NSMakePoint(25, 30)] != NSNotFound) {
        return 6;
    }
    view.horizontal = NO;
    [menu removeItem:separator];
    [view menuDidChange];
    view.highlightedItem = second;
    if (view.highlightedItem != second) {
        return 3;
    }
    [menu removeItem:second];
    [view menuDidChange];
    if (view.highlightedItem != nil || [view itemAtIndex:1] != nil) {
        return 4;
    }
    return 0;
}
