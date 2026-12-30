// SPDX-License-Identifier: MIT
// Checks controller-owned collapsed geometry, minimum-size limits and divider suppression.
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitViewItem.h>
#include <math.h>

int main(void)
{
    NSSplitViewController *controller = [[NSSplitViewController alloc] init];
    NSSplitView *split = [[NSSplitView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 500.0, 120.0)];
    split.vertical = YES;
    split.dividerStyle = NSSplitViewDividerStyleThin;
    NSViewController *firstController = [[NSViewController alloc] init];
    NSViewController *secondController = [[NSViewController alloc] init];
    NSSplitViewItem *first =
        [NSSplitViewItem sidebarWithViewController:firstController];
    NSSplitViewItem *second =
        [NSSplitViewItem splitViewItemWithViewController:secondController];
    first.minimumThickness = 80.0;
    second.minimumThickness = 100.0;
    controller.minimumThicknessForInlineSidebars = 90.0;
    controller.splitView = split;
    controller.splitViewItems = @[first, second];
    if (fabs(firstController.view.frame.size.width - 90.0) > 1e-6)
        return 1;
    first.collapsed = YES;
    if (firstController.view.frame.size.width != 0.0 ||
        secondController.view.frame.size.width != 499.0 ||
        ![split isSubviewCollapsed:firstController.view])
        return 2;
    first.collapsed = NO;
    if (firstController.view.frame.size.width < 90.0)
        return 3;
    controller.hidesFirstDivider = YES;
    if ([controller splitView:split shouldHideDividerAtIndex:0] == NO ||
        [split hitTest:NSMakePoint([split positionOfDividerAtIndex:0] + 0.5,
                                  60.0)] == split)
        return 4;
    return 0;
}
