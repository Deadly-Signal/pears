// SPDX-License-Identifier: MIT
// Verifies split-item model state only; controller layout/animation is not claimed.
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSViewController.h>
#import <math.h>

int main(void)
{
    NSViewController *controller = [[NSViewController alloc] init];
    NSSplitViewItem *item = [NSSplitViewItem sidebarWithViewController:controller];
    item.minimumThickness = 200.0;
    item.maximumThickness = 160.0;
    item.preferredThicknessFraction = 1.4;
    item.holdingPriority = 275.0f;
    item.collapsed = YES;
    item.springLoaded = YES;
    item.canCollapseFromWindowResize = YES;
    item.allowsFullHeightLayout = YES;
    id accessory = [[NSObject alloc] init];
    [item addTopAlignedAccessoryViewController:accessory];
    [item addTopAlignedAccessoryViewController:accessory];
    if (item.behavior != NSSplitViewItemBehaviorSidebar ||
        item.viewController != controller || item.minimumThickness != 200.0 ||
        item.maximumThickness != 200.0 ||
        item.preferredThicknessFraction != 1.0 ||
        item.holdingPriority != 275.0f || !item.isCollapsed ||
        !item.isSpringLoaded || !item.canCollapseFromWindowResize ||
        !item.allowsFullHeightLayout ||
        item.topAlignedAccessoryViewControllers.count != 1)
        return 1;
    item.maximumThickness = NAN;
    item.minimumThickness = INFINITY;
    item.preferredThicknessFraction = NAN;
    item.holdingPriority = NAN;
    if (item.maximumThickness != 200.0 || item.minimumThickness != 200.0 ||
        item.preferredThicknessFraction != 1.0 ||
        item.holdingPriority != 275.0f)
        return 3;
    NSViewController *replacement = [[NSViewController alloc] init];
    item.viewController = replacement;
    if (item.viewController == controller)
        return 4;
    item.prefersPreservingSiblingSizesOnCollapse = YES;
    item.canCollapse = NO;
    item.collapsed = NO;
    item.collapsed = YES;
    return !item.isCollapsed && item.prefersPreservingSiblingSizesOnCollapse
        ? 0 : 2;
}
