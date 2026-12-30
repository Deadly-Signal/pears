// SPDX-License-Identifier: MIT
#import <AppKit/NSSplitView.h>
#import <AppKit/NSSplitViewController.h>
#import <AppKit/NSSplitViewItem.h>
#import <AppKit/NSViewController.h>

@interface NSSplitView (BatchPrivate)
- (signed char)mouseDownCanMoveWindow;
@end

@interface NSSplitViewController (BatchPrivate)
- (signed char)_canOverlayItem:(NSSplitViewItem *)item;
- (void)_collapse:(signed char)collapse splitViewItem:(NSSplitViewItem *)item
      forceOverlay:(signed char)forceOverlay
 completionHandler:(void (^)(void))handler;
- (void)_updateHasItemToRevealOnEdgeHover;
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
    sidebar.minimumThickness = 120.0;
    sidebar.maximumThickness = 260.0;
    sidebar.holdingPriority = 700.0f;
    sidebar.revealsOnEdgeHoverInFullscreen = YES;
    [controller addSplitViewItem:sidebar];
    [controller addSplitViewItem:content];

    NSSplitView *split = controller.splitView;
    [split setFrame:(NSRect){NSZeroPoint, {600.0, 300.0}}];
    [split adjustSubviews];
    if (split.arrangedSubviews.count != 2 ||
        [split holdingPriorityForSubviewAtIndex:0] != 700.0f ||
        [split minPossiblePositionOfDividerAtIndex:0] < 120.0 ||
        [split mouseDownCanMoveWindow])
        return 1;

    __block BOOL completionCalled = NO;
    [controller _collapse:NO splitViewItem:sidebar forceOverlay:YES
        completionHandler:^{ completionCalled = YES; }];
    if (!completionCalled || !sidebar.isOverlaid || sidebar.isCollapsed ||
        ![controller _canOverlayItem:sidebar])
        return 2;

    [controller _collapse:YES splitViewItem:sidebar forceOverlay:NO
        completionHandler:nil];
    if (!sidebar.isCollapsed || sidebar.isOverlaid)
        return 3;
    [controller setMinimumThicknessForInlineSidebars:180.0];
    if ([split minPossiblePositionOfDividerAtIndex:0] < 180.0)
        return 4;
    return 0;
}
