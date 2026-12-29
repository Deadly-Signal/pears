// SPDX-License-Identifier: MIT
// Exercise NSTabView item ownership, selection, and view switching.
#import <AppKit/NSTabView.h>

int main(void)
{
    NSTabView *tabs = [[NSTabView alloc] initWithFrame:NSMakeRect(0, 0, 320, 200)];
    NSTabViewItem *one = [[NSTabViewItem alloc] initWithIdentifier:@"one"];
    NSTabViewItem *two = [[NSTabViewItem alloc] initWithIdentifier:@"two"];
    NSView *oneView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSView *twoView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    one.view = oneView;
    two.view = twoView;
    [tabs addTabViewItem:one];
    [tabs insertTabViewItem:two atIndex:0];
    if (tabs.numberOfTabViewItems != 2 || tabs.selectedTabViewItem != one ||
        [tabs tabViewItemAtIndex:0] != two ||
        [tabs indexOfTabViewItemWithIdentifier:@"one"] != 1)
        return 1;
    [tabs selectTabViewItemAtIndex:0];
    if (tabs.selectedTabViewItem != two || twoView.superview != tabs ||
        oneView.superview != nil)
        return 2;
    [tabs selectNextTabViewItem:nil];
    if (tabs.selectedTabViewItem != one || oneView.superview != tabs)
        return 3;
    [tabs removeTabViewItem:one];
    if (tabs.numberOfTabViewItems != 1 || tabs.selectedTabViewItem != two ||
        oneView.superview != nil)
        return 4;
    [tabs selectTabViewItemAtIndex:-1];
    return tabs.selectedTabViewItem == nil && twoView.superview == nil ? 0 : 5;
}
