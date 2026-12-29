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
    return controller.splitView != nil &&
        controller.splitView.arrangedSubviews.count == 1 ? 0 : 4;
}
