// SPDX-License-Identifier: MIT
// Batch-check tab chrome invalidation, content geometry, and controller sync.
#import <AppKit/NSTabView.h>
#import <AppKit/NSTabViewController.h>
#import <assert.h>

int main(void)
{
    NSTabView *tabs = [[NSTabView alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 120)];
    NSTabViewItem *one = [[NSTabViewItem alloc] initWithIdentifier:@"one"];
    NSTabViewItem *two = [[NSTabViewItem alloc] initWithIdentifier:@"two"];
    NSView *oneView = [[NSView alloc] initWithFrame:NSZeroRect];
    NSView *twoView = [[NSView alloc] initWithFrame:NSZeroRect];
    one.label = @"Overview";
    two.label = @"Details";
    one.view = oneView;
    two.view = twoView;
    [tabs addTabViewItem:one];
    [tabs insertTabViewItem:two atIndex:1];
    [tabs layout];
    assert(oneView.superview == tabs);
    assert(NSEqualRects(oneView.frame, tabs.contentRect));

    [tabs setNeedsDisplay:NO];
    one.color = [NSColor redColor];
    assert(tabs.needsDisplay);
    [tabs selectTabViewItem:two];
    assert(oneView.superview == nil && twoView.superview == tabs);
    assert(NSEqualRects(twoView.frame, tabs.contentRect));

    NSTabViewController *controller = [[NSTabViewController alloc] init];
    NSViewController *first = [[NSViewController alloc] init];
    NSViewController *second = [[NSViewController alloc] init];
    first.title = @"First";
    second.title = @"Second";
    [controller insertChildViewController:first atIndex:0];
    [controller insertChildViewController:second atIndex:1];
    [controller loadView];
    controller.selectedTabViewItemIndex = 1;
    assert(controller.tabView.selectedTabViewItem ==
        controller.tabViewItems[1]);
    assert(first.view.superview == nil);
    assert(second.view.superview == controller.tabView);
    [controller removeChildViewControllerAtIndex:1];
    assert(second.parentViewController == nil);
    assert(controller.tabViewItems.count == 1);
    return 0;
}
