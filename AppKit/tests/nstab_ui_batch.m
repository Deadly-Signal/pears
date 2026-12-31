// SPDX-License-Identifier: MIT
// Validate measured tab geometry, keyboard activation, ownership and transitions.
#import <AppKit/NSTabView.h>
#import <AppKit/NSTabViewController.h>
#import <AppKit/NSFont.h>
#import <assert.h>

int main(void)
{
    NSTabView *tabs = [[NSTabView alloc]
        initWithFrame:NSMakeRect(0, 0, 320, 180)];
    tabs.font = [NSFont systemFontOfSize:15.0];
    NSTabViewItem *shortItem = [[NSTabViewItem alloc] initWithIdentifier:@"short"];
    NSTabViewItem *longItem = [[NSTabViewItem alloc] initWithIdentifier:@"long"];
    shortItem.label = @"A";
    longItem.label = @"A significantly wider label";
    [tabs addTabViewItem:shortItem];
    [tabs addTabViewItem:longItem];
    [tabs layout];
    NSSize withLongLabel = tabs.minimumSize;
    [tabs removeTabViewItem:longItem];
    NSSize withShortLabel = tabs.minimumSize;
    assert(withLongLabel.width > withShortLabel.width);
    assert(shortItem.tabView == tabs && longItem.tabView == tabs);

    [tabs _keyboardNavigateToTabAtIndex:1];
    assert(tabs.selectedTabViewItem == shortItem);
    [tabs _keyboardNavigateDoSelectOfFocusItem:longItem];
    assert(tabs.selectedTabViewItem == longItem);
    assert(longItem.tabView == nil);

    NSTabViewController *controller = [[NSTabViewController alloc] init];
    NSViewController *first = [[NSViewController alloc] init];
    NSViewController *second = [[NSViewController alloc] init];
    first.title = @"First";
    second.title = @"Second";
    [controller insertChildViewController:first atIndex:0];
    [controller insertChildViewController:second atIndex:1];
    [controller loadView];
    controller.transitionOptions = 1;
    controller.selectedTabViewItemIndex = 1;
    assert(controller.selectedChildViewController == second);
    assert(second.parentViewController == controller);
    assert(second.view.superview == controller.tabView);
    [controller removeChildViewControllerAtIndex:1];
    assert(second.parentViewController == nil);
    return 0;
}
