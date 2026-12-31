// SPDX-License-Identifier: MIT
// Focused model checks for tab item ownership, selection and visible indexing.
#import <AppKit/NSTabBar.h>

int main(void)
{
    NSTabBar *bar = [[NSTabBar alloc] initWithFrame:NSMakeRect(0.0, 0.0, 300.0, 30.0)];
    NSTabBarItem *first = [[NSTabBarItem alloc] init];
    NSTabBarItem *hidden = [[NSTabBarItem alloc] init];
    NSTabBarItem *last = [[NSTabBarItem alloc] init];
    first.label = @"First";
    hidden.hideTab = YES;
    last.label = @"Last";
    [bar addTabBarViewItem:first];
    [bar addTabBarViewItem:hidden];
    [bar addTabBarViewItem:last];
    if (bar.tabBarViewItems.count != 3 || bar.selectedTabButtonIndex != 0 ||
        [bar visibleTabBarViewItemAtIndex:1] != last ||
        [bar tabBarViewItemAtPoint:NSMakePoint(250.0, 10.0)] != last)
        return 1;
    [bar selectTabBarViewItem:last];
    if (bar.selectedTabButtonIndex != 2)
        return 2;
    [bar moveTabBarViewItem:last toIndex:0];
    if ([bar tabBarViewItemAtIndex:0] != last || bar.selectedTabButtonIndex != 0)
        return 3;
    [bar removeTabBarViewItem:first];
    if (bar.tabBarViewItems.count != 2 || [bar indexOfTabBarViewItem:first] != NSNotFound)
        return 4;
    return 0;
}
