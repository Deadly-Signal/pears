// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitView.h>
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSViewController.h>

@interface NSSplitViewController (Batch2Private)
- (void)_startObservingEdgeHover;
- (void)_stopObservingEdgeHover;
- (void)_uncollapseEdgeRevealItem:(NSSplitViewItem *)item;
- (void)_collapse:(signed char)collapse splitViewItem:(NSSplitViewItem *)item
      forceOverlay:(signed char)forceOverlay
 completionHandler:(void (^)(void))handler;
@end

int main(void)
{
    NSSplitViewController *controller = [[NSSplitViewController alloc] init];
    NSViewController *sidebarController = [[NSViewController alloc] init];
    NSViewController *contentController = [[NSViewController alloc] init];
    NSSplitViewItem *sidebar =
        [NSSplitViewItem sidebarWithViewController:sidebarController];
    NSSplitViewItem *content =
        [NSSplitViewItem splitViewItemWithViewController:contentController];
    sidebar.minimumThickness = 90.0;
    sidebar.maximumThickness = 240.0;
    sidebar.revealsOnEdgeHoverInFullscreen = YES;
    [controller addSplitViewItem:sidebar];
    [controller addSplitViewItem:content];

    NSSplitView *split = controller.splitView;
    [split setFrame:(NSRect){NSZeroPoint, {500.0, 240.0}}];
    [split adjustSubviews];
    if (split.arrangedSubviews.count != 2 ||
        [split minPossiblePositionOfDividerAtIndex:0] < 90.0)
        return 1;

    [controller _collapse:YES splitViewItem:sidebar forceOverlay:NO
        completionHandler:nil];
    if (!sidebar.isCollapsed)
        return 2;
    [controller _uncollapseEdgeRevealItem:sidebar];
    if (sidebar.isCollapsed || !sidebar.isOverlaid)
        return 3;

    [controller setMinimumThicknessForInlineSidebars:150.0];
    if ([split minPossiblePositionOfDividerAtIndex:0] < 150.0)
        return 4;

    [controller _startObservingEdgeHover];
    [controller _stopObservingEdgeHover];
    [controller _collapse:YES splitViewItem:sidebar forceOverlay:NO
        completionHandler:nil];
    return sidebar.isCollapsed && !sidebar.isOverlaid ? 0 : 5;
}
