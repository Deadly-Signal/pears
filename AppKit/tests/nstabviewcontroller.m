// SPDX-License-Identifier: MIT
// Validate tab item selection and controller view switching without tab chrome.
#import <AppKit/NSTabViewController.h>
#import <AppKit/NSTabView.h>

int main(void)
{
    NSTabViewController *controller = [[NSTabViewController alloc] init];
    NSViewController *firstChild = [[NSViewController alloc] init];
    NSViewController *secondChild = [[NSViewController alloc] init];
    [firstChild setTitle:@"First"];
    [secondChild setTitle:@"Second"];
    [controller insertChildViewController:firstChild atIndex:0];
    [controller insertChildViewController:secondChild atIndex:1];
    if (controller.tabViewItems.count != 2 ||
        controller.selectedTabViewItemIndex != 0 ||
        [controller tabViewItemForViewController:firstChild] !=
            controller.tabViewItems[0])
        return 1;

    [controller loadView];
    NSView *firstView = firstChild.view;
    NSView *secondView = secondChild.view;
    if (firstView.superview != controller.view || secondView.superview != nil)
        return 2;
    NSTabView *tabView = [[NSTabView alloc] initWithFrame:NSZeroRect];
    controller.tabView = tabView;
    if (tabView.tabViewItems.count != 2 ||
        tabView.selectedTabViewItem != controller.tabViewItems[0] ||
        controller.childViewControllers.count != 2 ||
        firstChild.parentViewController != controller)
        return 6;
    controller.selectedTabViewItemIndex = 1;
    if (firstView.superview != nil || secondView.superview != controller.view)
        return 3;
    if (tabView.selectedTabViewItem != controller.tabViewItems[1])
        return 7;
    [controller removeTabViewItem:controller.tabViewItems[1]];
    if (controller.selectedTabViewItemIndex != 0 ||
        controller.tabViewItems.count != 1 ||
        firstView.superview != controller.view || secondView.superview != nil ||
        tabView.selectedTabViewItem != controller.tabViewItems[0])
        return 9;
    [controller insertTabViewItem:controller.tabViewItems.firstObject atIndex:0];
    [controller insertChildViewController:secondChild atIndex:1];
    if (controller.tabViewItems.count != 2 ||
        controller.selectedTabViewItemIndex != 0 ||
        firstView.superview != controller.view || secondView.superview != nil)
        return 10;
    [tabView selectTabViewItemAtIndex:0];
    if (controller.selectedTabViewItemIndex != 0 ||
        firstView.superview != controller.view || secondView.superview != nil)
        return 8;

    controller.tabStyle = 3;
    controller.transitionOptions = 5;
    controller.canPropagateSelectedChildViewControllerTitle = YES;
    [controller moveTabViewItem:controller.tabViewItems[1] toIndex:0];
    if (controller.selectedTabViewItemIndex != 0 ||
        controller.tabStyle != 3 || controller.transitionOptions != 5 ||
        !controller.canPropagateSelectedChildViewControllerTitle ||
        secondView.superview != controller.view)
        return 4;

    [controller removeChildViewControllerAtIndex:0];
    return controller.tabViewItems.count == 1 &&
        secondView.superview == nil &&
        firstChild.parentViewController == nil &&
        controller.childViewControllers.count == 1 &&
        tabView.tabViewItems.count == 1 ? 0 : 5;
}
