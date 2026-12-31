// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSViewController.h>

@interface NSSplitViewItem (AnimationBatch)
- (void)setCollapsed:(signed char)value animated:(signed char)animated;
@end
@interface NSSplitViewController (AnimationBatch)
- (void)_collapse:(signed char)collapse splitViewItem:(NSSplitViewItem *)item
      forceOverlay:(signed char)forceOverlay
 completionHandler:(void (^)(void))handler;
@end

int main(void)
{
    NSSplitViewController *controller = [[NSSplitViewController alloc] init];
    NSSplitViewItem *sidebar = [NSSplitViewItem sidebarWithViewController:
        [[NSViewController alloc] init]];
    NSSplitViewItem *content = [NSSplitViewItem
        splitViewItemWithViewController:[[NSViewController alloc] init]];
    sidebar.minimumThickness = 80.0;
    [controller addSplitViewItem:sidebar];
    [controller addSplitViewItem:content];
    NSSplitView *split = controller.splitView;
    split.frame = NSMakeRect(0.0, 0.0, 500.0, 200.0);
    [split adjustSubviews];
    double expanded = [split positionOfDividerAtIndex:0];
    [sidebar setCollapsed:YES animated:YES];
    if (!sidebar.isCollapsed || !sidebar.isAnimating ||
        [split positionOfDividerAtIndex:0] == expanded)
        return 1;
    [sidebar setCollapsed:NO animated:NO];
    if (sidebar.isAnimating || sidebar.isCollapsed)
        return 2;
    sidebar.overlaid = YES;
    [controller _collapse:NO splitViewItem:sidebar forceOverlay:YES
        completionHandler:nil];
    return sidebar.isOverlaid && !sidebar.isCollapsed ? 0 : 3;
}
