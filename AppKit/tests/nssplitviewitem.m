// SPDX-License-Identifier: MIT
// Verifies split-item model state only; controller layout/animation is not claimed.
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSViewController.h>
#import <Foundation/NSNumber.h>
#include <float.h>
#import <math.h>

@interface NSSplitViewItem (NSSplitViewItemFixturePrivate)
- (signed char)isInspector;
- (void)setBehavior:(NSSplitViewItemBehavior)behavior;
@end

int main(void)
{
    NSViewController *controller = [[NSViewController alloc] init];
    NSSplitViewItem *item = [NSSplitViewItem sidebarWithViewController:controller];
    item.minimumThickness = 200.0;
    item.maximumThickness = 160.0;
    item.preferredThicknessFraction = 1.4;
    item.holdingPriority = 275.0f;
    [item _setOverrideHoldingPriority:@300.0f];
    item.collapsed = YES;
    item.springLoaded = YES;
    item.canCollapseFromWindowResize = YES;
    item.allowsFullHeightLayout = YES;
    id accessory = [[NSObject alloc] init];
    [item addTopAlignedAccessoryViewController:accessory];
    [item addTopAlignedAccessoryViewController:accessory];
    id secondAccessory = [[NSObject alloc] init];
    [item insertTopAlignedAccessoryViewController:secondAccessory atIndex:0];
    [item insertBottomAlignedAccessoryViewController:accessory atIndex:0];
    [item insertTopAlignedAccessoryViewController:[[NSObject alloc] init] atIndex:-1];
    [item insertBottomAlignedAccessoryViewController:[[NSObject alloc] init] atIndex:2];
    if (item.behavior != NSSplitViewItemBehaviorSidebar ||
        !item.isSidebar || item.isInspector ||
        item.viewController != controller || item.minimumThickness != 160.0 ||
        item.maximumThickness != 160.0 ||
        item.preferredThicknessFraction != 1.0 ||
        item.holdingPriority != 275.0f ||
        item._effectiveHoldingPriority != 300.0f || !item.isCollapsed ||
        !item.isSpringLoaded || !item.canCollapseFromWindowResize ||
        !item.allowsFullHeightLayout ||
        item.topAlignedAccessoryViewControllers.count != 2 ||
        item.topAlignedAccessoryViewControllers[0] != secondAccessory ||
        item.bottomAlignedAccessoryViewControllers.count != 1)
        return 1;
    [item removeTopAlignedAccessoryViewControllerAtIndex:0];
    [item removeTopAlignedAccessoryViewControllerAtIndex:20];
    [item removeBottomAlignedAccessoryViewControllerAtIndex:-1];
    if (item.topAlignedAccessoryViewControllers.count != 1 ||
        item.topAlignedAccessoryViewControllers[0] != accessory ||
        item.bottomAlignedAccessoryViewControllers.count != 1)
        return 5;
    item.maximumThickness = NAN;
    item.minimumThickness = INFINITY;
    item.preferredThicknessFraction = NAN;
    item.holdingPriority = NAN;
    if (item.maximumThickness != DBL_MAX || item.minimumThickness != 160.0 ||
        item.preferredThicknessFraction != 1.0 ||
        item.holdingPriority != 275.0f)
        return 3;
    [item _setOverrideHoldingPriority:nil];
    if (item._overrideHoldingPriority != nil ||
        item._effectiveHoldingPriority != 275.0f)
        return 12;
    [item _setOverrideHoldingPriority:@275.0f];
    if (item._effectiveHoldingPriority != 275.0f)
        return 13;
    item.holdingPriority = 325.0f;
    if (item._effectiveHoldingPriority != 275.0f)
        return 14;
    item.minimumThickness = 12.0;
    item.maximumThickness = 84.0;
    item.automaticMaximumThickness = -INFINITY;
    if (item.minimumThickness != 12.0 || item.maximumThickness != 84.0 ||
        item.automaticMaximumThickness != 12.0)
        return 6;
    item.automaticMaximumThickness = 40.0;
    item.minimumThickness = 20.0;
    item.maximumThickness = 30.0;
    if (item.automaticMaximumThickness != 30.0 ||
        item.preferredThicknessFraction != 1.0)
        return 19;
    NSArray *replacementAccessories = @[accessory, secondAccessory];
    item.topAlignedAccessoryViewControllers = replacementAccessories;
    item.bottomAlignedAccessoryViewControllers = replacementAccessories;
    [item addTopAlignedAccessoryViewController:[[NSObject alloc] init]];
    [item addBottomAlignedAccessoryViewController:[[NSObject alloc] init]];
    if (item.topAlignedAccessoryViewControllers.count != 3 ||
        item.bottomAlignedAccessoryViewControllers.count != 3)
        return 7;
    item.topAlignedAccessoryViewControllers = nil;
    item.bottomAlignedAccessoryViewControllers = nil;
    if (item.topAlignedAccessoryViewControllers.count != 0 ||
        item.bottomAlignedAccessoryViewControllers.count != 0)
        return 8;
    NSViewController *replacement = [[NSViewController alloc] init];
    item.viewController = replacement;
    if (item.viewController == controller)
        return 4;
    item.prefersPreservingSiblingSizesOnCollapse = YES;
    item.canCollapse = NO;
    item.collapsed = NO;
    item.collapsed = YES;
    if (item.isCollapsed || item._isEffectivelyCollapsed != YES ||
        item.prefersPreservingSiblingSizesOnCollapse == NO)
        return 2;
    item.canCollapse = YES;
    if (item._isEffectivelyCollapsed || item.isCollapsed)
        return 9;
    item.collapsed = YES;
    if (!item.isCollapsed || !item._isEffectivelyCollapsed)
        return 10;
    item.canCollapse = NO;
    if (item.isCollapsed || !item._isEffectivelyCollapsed)
        return 11;
    [item setBehavior:NSSplitViewItemBehaviorInspector];
    if (item.behavior != NSSplitViewItemBehaviorInspector ||
        item.isSidebar || !item.isInspector)
        return 15;
    [item setBehavior:99];
    if (item.behavior != NSSplitViewItemBehaviorInspector)
        return 16;
    item.sidebar = YES;
    if (item.behavior != NSSplitViewItemBehaviorSidebar ||
        !item.isSidebar || item.isInspector)
        return 17;
    item.sidebar = NO;
    return item.behavior == NSSplitViewItemBehaviorDefault &&
        !item.isSidebar && !item.isInspector ? 0 : 18;
}
