// SPDX-License-Identifier: MIT
// This fixture validates item/controller state, not divider layout or animation.
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitView.h>
#import <AppKit/NSSplitViewItem.h>

int main(void)
{
    NSSplitViewController *controller = [[NSSplitViewController alloc] init];
    NSViewController *firstChild = [[NSViewController alloc] init];
    NSViewController *secondChild = [[NSViewController alloc] init];
    NSSplitViewItem *first = [NSSplitViewItem sidebarWithViewController:firstChild];
    NSSplitViewItem *second = [NSSplitViewItem inspectorWithViewController:secondChild];

    controller.minimumThicknessForInlineSidebars = 180.0;
    controller.minimumThicknessForInlineSidebars = -10.0;
    controller.considersWindowMinSizeWhenGrowing = YES;
    controller.hidesFirstDivider = YES;
    controller.hidesLastDivider = YES;
    [controller addSplitViewItem:first];
    [controller insertSplitViewItem:second atIndex:0];
    if (controller.splitViewItems.count != 2 ||
        controller.splitViewItems[0] != second ||
        [controller splitViewItemForViewController:firstChild] != first ||
        controller.minimumSizeForInlineSidebars != 180.0 ||
        !controller.considersWindowMinSizeWhenGrowing ||
        !controller.hidesFirstDivider || !controller.hidesLastDivider)
        return 1;

    [controller removeSplitViewItem:second];
    [controller insertChildViewController:secondChild atIndex:-1];
    if (controller.splitViewItems.count != 2 ||
        [(NSSplitViewItem *)controller.splitViewItems[0] viewController] !=
            secondChild)
        return 2;
    [controller removeChildViewControllerAtIndex:0];
    if (controller.splitViewItems.count != 1)
        return 3;
    [controller loadView];
    NSSplitView *splitView = controller.splitView;
    if (splitView == nil || splitView.arrangedSubviews.count != 1 ||
        controller.childViewControllers.count != 1 ||
        controller.childViewControllers[0] !=
            ((NSSplitViewItem *)controller.splitViewItems[0]).viewController)
        return 4;

    NSSplitViewItem *emptyItem = [[NSSplitViewItem alloc] init];
    NSViewController *thirdChild = [[NSViewController alloc] init];
    NSSplitViewItem *third = [NSSplitViewItem
        splitViewItemWithViewController:thirdChild];
    [controller insertSplitViewItem:emptyItem atIndex:0];
    [controller insertSplitViewItem:third atIndex:1];
    if (splitView.arrangedSubviews.count != 2 ||
        splitView.arrangedSubviews[0] != firstChild.view ||
        splitView.arrangedSubviews[1] != thirdChild.view)
        return 8;
    NSSplitViewItem *duplicateControllerItem = [[NSSplitViewItem alloc] init];
    duplicateControllerItem.viewController = firstChild;
    [controller addSplitViewItem:duplicateControllerItem];
    if (controller.splitViewItems.count != 3 ||
        splitView.arrangedSubviews.count != 2 ||
        controller.childViewControllers.count != 2)
        return 9;
    NSSplitViewController *otherController =
        [[NSSplitViewController alloc] init];
    [otherController addSplitViewItem:duplicateControllerItem];
    if (otherController.splitViewItems.count != 1 ||
        otherController.childViewControllers.count != 1)
        return 11;
    NSSplitViewItem *selfItem = [[NSSplitViewItem alloc] init];
    selfItem.viewController = controller;
    [controller addSplitViewItem:selfItem];
    if ([controller.splitViewItems containsObject:selfItem])
        return 12;
    [controller removeSplitViewItem:emptyItem];
    [controller removeSplitViewItem:third];
    if (controller.childViewControllers.count != 1 ||
        splitView.arrangedSubviews.count != 1)
        return 10;

    NSSplitViewItem *remaining = controller.splitViewItems[0];
    remaining.minimumThickness = 75.0;
    remaining.maximumThickness = 240.0;
    remaining.holdingPriority = 315.0f;
    controller.minimumThicknessForInlineSidebars = 90.0;
    remaining.sidebar = YES;
    if (![controller splitView:splitView canCollapseSubview:
            splitView.arrangedSubviews[0]] ||
        [controller splitView:splitView holdingPriorityForViewAtIndex:0] !=
            315.0f ||
        [controller splitView:splitView
            constrainMinCoordinate:0.0 ofSubviewAt:0] < 90.0 ||
        [controller splitView:splitView
            constrainMaxCoordinate:1000.0 ofSubviewAt:0] > 240.0)
        return 5;

    remaining.canCollapse = NO;
    if ([controller splitView:splitView canCollapseSubview:
            splitView.arrangedSubviews[0]])
        return 6;
    [controller removeSplitViewItem:remaining];
    return controller.childViewControllers.count == 0 &&
        splitView.arrangedSubviews.count == 0 ? 0 : 7;
}
