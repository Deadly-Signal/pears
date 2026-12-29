// SPDX-License-Identifier: MIT
// Validate tab item selection and controller view switching without tab chrome.
#import <AppKit/NSTabViewController.h>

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
    controller.selectedTabViewItemIndex = 1;
    if (firstView.superview != nil || secondView.superview != controller.view)
        return 3;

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
        secondView.superview == nil ? 0 : 5;
}
