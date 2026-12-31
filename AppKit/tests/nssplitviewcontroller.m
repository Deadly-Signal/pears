// SPDX-License-Identifier: MIT
// This fixture validates item/controller state, not divider layout or animation.
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitView.h>
#import <AppKit/NSSplitViewItem.h>
#import <Foundation/NSNumber.h>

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
    [remaining _setOverrideHoldingPriority:@(425.0f)];
    controller.minimumThicknessForInlineSidebars = 90.0;
    remaining.sidebar = YES;
    if (![controller splitView:splitView canCollapseSubview:
            splitView.arrangedSubviews[0]] ||
        ![controller splitView:splitView
            shouldCollapseSubview:splitView.arrangedSubviews[0]
            forDoubleClickOnDividerAt:0] ||
        [controller splitView:splitView
            shouldCollapseSubview:splitView.arrangedSubviews[0]
            forDoubleClickOnDividerAt:-1] ||
        [controller splitView:splitView
            shouldCollapseSubview:splitView.arrangedSubviews[0]
            forDoubleClickOnDividerAt:1] ||
        ![controller splitView:splitView doubleClickedOnDividerAtIndex:0] ||
        [controller splitView:splitView doubleClickedOnDividerAtIndex:-1] ||
        [controller splitView:splitView doubleClickedOnDividerAtIndex:1] ||
        [controller splitView:splitView holdingPriorityForViewAtIndex:0] !=
            425.0f ||
        [controller splitView:splitView
            constrainMinCoordinate:0.0 ofSubviewAt:0] < 90.0 ||
        [controller splitView:splitView
            constrainMaxCoordinate:1000.0 ofSubviewAt:0] > 240.0)
        return 5;
    NSView *unrelatedView = [[NSView alloc] init];
    if ([controller splitView:splitView
            shouldCollapseSubview:unrelatedView
            forDoubleClickOnDividerAt:0])
        return 20;

    remaining.canCollapse = NO;
    if ([controller splitView:splitView canCollapseSubview:
            splitView.arrangedSubviews[0]] ||
        [controller splitView:splitView
            shouldCollapseSubview:splitView.arrangedSubviews[0]
            forDoubleClickOnDividerAt:0] ||
        [controller splitView:splitView doubleClickedOnDividerAtIndex:0])
        return 6;
    [controller removeSplitViewItem:remaining];
    if (controller.childViewControllers.count != 0 ||
        splitView.arrangedSubviews.count != 0)
        return 7;

    NSSplitViewController *geometryController =
        [[NSSplitViewController alloc] init];
    NSSplitView *geometrySplit = [[NSSplitView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 500.0, 300.0)];
    geometrySplit.vertical = YES;
    geometrySplit.dividerStyle = NSSplitViewDividerStyleThin;
    NSViewController *leadingController = [[NSViewController alloc] init];
    NSViewController *trailingController = [[NSViewController alloc] init];
    NSSplitViewItem *leadingItem = [NSSplitViewItem
        splitViewItemWithViewController:leadingController];
    NSSplitViewItem *trailingItem = [NSSplitViewItem
        splitViewItemWithViewController:trailingController];
    leadingItem.minimumThickness = 60.0;
    leadingItem.maximumThickness = 180.0;
    trailingItem.minimumThickness = 90.0;
    geometryController.splitView = geometrySplit;
    geometryController.splitViewItems = @[leadingItem, trailingItem];
    leadingController.view.frame = NSMakeRect(20.0, 0.0, 100.0, 300.0);
    geometryController.minimumThicknessForInlineSidebars = 80.0;
    leadingItem.sidebar = YES;
    double lower = [geometryController splitView:geometrySplit
        constrainMinCoordinate:0.0 ofSubviewAt:0];
    double upper = [geometryController splitView:geometrySplit
        constrainMaxCoordinate:500.0 ofSubviewAt:0];
    if (lower != 100.0 || upper != 200.0)
        return 18;
    geometrySplit.vertical = NO;
    leadingController.view.frame = NSMakeRect(0.0, 25.0, 500.0, 100.0);
    lower = [geometryController splitView:geometrySplit
        constrainMinCoordinate:0.0 ofSubviewAt:0];
    upper = [geometryController splitView:geometrySplit
        constrainMaxCoordinate:500.0 ofSubviewAt:0];
    if (lower != 105.0 || upper != 205.0)
        return 19;

    NSSplitViewController *replacementController =
        [[NSSplitViewController alloc] init];
    NSViewController *replacementChild = [[NSViewController alloc] init];
    NSViewController *discardedChild = [[NSViewController alloc] init];
    NSSplitViewItem *replacementItem = [NSSplitViewItem
        splitViewItemWithViewController:replacementChild];
    NSSplitViewItem *discardedItem = [NSSplitViewItem
        splitViewItemWithViewController:discardedChild];
    replacementController.splitViewItems = @[replacementItem, discardedItem];
    [replacementController loadView];
    NSSplitView *oldSplitView = replacementController.splitView;
    NSSplitView *newSplitView = [[NSSplitView alloc] init];
    replacementController.splitView = newSplitView;
    if (replacementChild.parentViewController != replacementController ||
        discardedChild.parentViewController != replacementController ||
        oldSplitView.arrangedSubviews.count != 0 ||
        newSplitView.arrangedSubviews.count != 2)
        return 13;

    replacementController.splitViewItems = @[replacementItem, replacementItem];
    if (replacementController.splitViewItems.count != 1 ||
        replacementController.childViewControllers.count != 1 ||
        discardedChild.parentViewController != nil ||
        newSplitView.arrangedSubviews.count != 1 ||
        newSplitView.arrangedSubviews[0] != replacementChild.view)
        return 14;
    replacementController.splitViewItems = @[];
    if (replacementController.childViewControllers.count != 0 ||
        replacementChild.parentViewController != nil ||
        newSplitView.arrangedSubviews.count != 0)
        return 15;

    return replacementController.childViewControllers.count == 0 &&
        newSplitView.arrangedSubviews.count == 0 &&
        replacementChild.parentViewController == nil ? 0 : 17;
}
