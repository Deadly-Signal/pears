// SPDX-License-Identifier: MIT
// Validate tab item selection and controller view switching without tab chrome.
#import <AppKit/NSTabViewController.h>
#import <AppKit/NSTabView.h>
#import <AppKit/NSToolbar.h>

@interface NSTabViewController (ToolbarFixture)
- (void)_selectTabFromToolbarItem:(NSToolbarItem *)item;
@end

int main(void)
{
    if ([NSTabViewController defaultTransitionOptions] != 0)
        return 15;
    NSTabViewController *controller = [[NSTabViewController alloc] init];
    NSViewController *firstChild = [[NSViewController alloc] init];
    NSViewController *secondChild = [[NSViewController alloc] init];
    [firstChild setTitle:@"First"];
    [secondChild setTitle:@"Second"];
    [controller insertChildViewController:firstChild atIndex:0];
    [controller insertChildViewController:secondChild atIndex:1];
    if (controller.tabViewItems.count != 2 ||
        controller.selectedTabViewItemIndex != 0 ||
        controller.selectedChildViewController != firstChild ||
        ![controller.tabViewItems[0].label isEqualToString:@"First"] ||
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
    NSTabView *unownedTabView = [[NSTabView alloc] initWithFrame:NSZeroRect];
    NSTabViewItem *unownedItem = [[NSTabViewItem alloc]
        initWithIdentifier:@"unowned"];
    if (![controller tabView:unownedTabView
        shouldSelectTabViewItem:unownedItem])
        return 16;
    [controller tabView:unownedTabView didSelectTabViewItem:unownedItem];
    [controller tabViewDidChangeNumberOfTabViewItems:unownedTabView];
    if (controller.selectedTabViewItemIndex != 0 ||
        controller.tabViewItems.count != 2)
        return 17;
    controller.tabViewItems = @[];
    [controller tabViewDidChangeNumberOfTabViewItems:unownedTabView];
    if (controller.tabViewItems.count != 0)
        return 19;
    [controller insertChildViewController:firstChild atIndex:0];
    [controller insertChildViewController:secondChild atIndex:1];
    if (controller.selectedTabViewItemIndex != 0 ||
        controller.tabViewItems.count != 2)
        return 20;
    NSToolbar *toolbar = [[NSToolbar alloc] initWithIdentifier:@"tabs"];
    NSArray *allowed = [controller toolbarAllowedItemIdentifiers:toolbar];
    NSArray *defaults = [controller toolbarDefaultItemIdentifiers:toolbar];
    NSArray *selectable = [controller toolbarSelectableItemIdentifiers:toolbar];
    if (allowed.count != 2 || defaults.count != 2 || selectable.count != 2 ||
        ![allowed[0] isEqualToString:defaults[0]])
        return 12;
    NSToolbarItem *tabToolbarItem = [controller toolbar:toolbar
        itemForItemIdentifier:allowed[1] willBeInsertedIntoToolbar:YES];
    if (tabToolbarItem == nil || ![tabToolbarItem.label isEqualToString:@"Second"])
        return 13;
    [secondChild setTitle:@"Renamed"];
    tabToolbarItem = [controller toolbar:toolbar
        itemForItemIdentifier:allowed[1] willBeInsertedIntoToolbar:NO];
    if (tabToolbarItem == nil ||
        ![tabToolbarItem.label isEqualToString:@"Renamed"])
        return 24;
    [controller _selectTabFromToolbarItem:tabToolbarItem];
    if (controller.selectedTabViewItemIndex != 1)
        return 14;
    controller.selectedTabViewItemIndex = 1;
    controller.canPropagateSelectedChildViewControllerTitle = YES;
    if (firstView.superview != nil || secondView.superview != controller.view ||
        controller.selectedChildViewController != secondChild ||
        ![controller.title isEqualToString:@"Second"])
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
    [tabView selectTabViewItemAtIndex:1];
    if (controller.selectedTabViewItemIndex != 1 ||
        firstView.superview != nil || secondView.superview != controller.view)
        return 23;
    [controller tabView:tabView didSelectTabViewItem:controller.tabViewItems[1]];
    [controller tabViewDidChangeNumberOfTabViewItems:tabView];
    if (controller.selectedTabViewItemIndex != 1 ||
        controller.tabViewItems.count != 2)
        return 18;

    controller.tabStyle = 3;
    controller.transitionOptions = 5;
    controller.canPropagateSelectedChildViewControllerTitle = YES;
    [tabView setNeedsDisplay:NO];
    [tabView setNeedsLayout:NO];
    [controller.view setNeedsDisplay:NO];
    [controller.view setNeedsLayout:NO];
    controller.tabStyle = 3;
    if (tabView.needsDisplay || tabView.needsLayout ||
        controller.view.needsDisplay || controller.view.needsLayout)
        return 21;
    controller.tabStyle = 4;
    if (tabView.needsDisplay != YES || tabView.needsLayout != YES ||
        controller.view.needsDisplay != YES ||
        controller.view.needsLayout != YES || controller.tabStyle != 4)
        return 22;
    controller.tabStyle = 3;
    [controller moveTabViewItem:controller.tabViewItems[1] toIndex:0];
    if (controller.selectedTabViewItemIndex != 0 ||
        controller.tabStyle != 3 || controller.transitionOptions != 5 ||
        !controller.canPropagateSelectedChildViewControllerTitle ||
        secondView.superview != controller.view)
        return 4;
    controller.canPropagateSelectedChildViewControllerTitle = NO;
    [controller setTitle:@"Container"];
    if (![controller.title isEqualToString:@"Container"])
        return 11;

    [controller removeChildViewControllerAtIndex:0];
    return controller.tabViewItems.count == 1 &&
        secondView.superview == nil &&
        firstChild.parentViewController == nil &&
        controller.childViewControllers.count == 1 &&
        tabView.tabViewItems.count == 1 ? 0 : 5;
}
