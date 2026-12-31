// SPDX-License-Identifier: MIT
// Validate layout-backed tab hit-testing, selection, and controller integration.
#import <AppKit/NSTabView.h>
#import <AppKit/NSTabViewController.h>
#import <AppKit/NSSegmentedControl.h>
#import <assert.h>

int main(void)
{
    NSTabView *tabs = [[NSTabView alloc]
        initWithFrame:NSMakeRect(0, 0, 260, 140)];
    NSTabViewItem *first = [[NSTabViewItem alloc] initWithIdentifier:@"first"];
    NSTabViewItem *second = [[NSTabViewItem alloc] initWithIdentifier:@"second"];
    first.label = @"General";
    second.label = @"Advanced";
    [tabs addTabViewItem:first];
    [tabs addTabViewItem:second];
    [tabs layout];
    NSRect content = tabs.contentRect;
    assert(content.size.height < tabs.bounds.size.height);
    NSPoint tabPoint = NSMakePoint(8, NSMaxY(tabs.bounds) - 10);
    if (tabs.isFlipped)
        tabPoint.y = 10;
    assert([tabs hitTest:tabPoint] == tabs);
    assert(tabs.minimumSize.width >= 28);
    tabs.tabPosition = 3;
    [tabs layout];
    NSRect sideContent = tabs.contentRect;
    assert(sideContent.size.width < tabs.bounds.size.width);
    assert(sideContent.size.height == tabs.bounds.size.height - 2);
    assert([tabs hitTest:NSMakePoint(10, 10)] == tabs);
    tabs.tabPosition = 0;
    [tabs layout];
    tabs.usesSegmentedControl = YES;
    [tabs layout];
    NSSegmentedControl *nativeTabs = nil;
    for (NSView *subview in tabs.subviews) {
        if ([subview isKindOfClass:[NSSegmentedControl class]]) {
            nativeTabs = (NSSegmentedControl *)subview;
            break;
        }
    }
    assert(nativeTabs != nil);
    assert(nativeTabs.segmentCount == 2);
    assert(nativeTabs.frame.size.height == 28.0);
    assert([nativeTabs widthForSegment:0] > 0.0);
    assert(nativeTabs.selectedSegment == [tabs indexOfTabViewItem:
        tabs.selectedTabViewItem]);
    assert([nativeTabs widthForSegment:1] > [nativeTabs widthForSegment:0]);
    [tabs selectTabViewItem:second];
    [tabs layout];
    assert(nativeTabs.selectedSegment == 1);
    NSRect segmentedContent = tabs.contentRect;
    assert(segmentedContent.origin.y == 30);
    assert(segmentedContent.size.height == tabs.bounds.size.height - 31);
    assert([tabs hitTest:NSMakePoint(8, 10)] == tabs);
    tabs.usesSegmentedControl = NO;
    [tabs selectTabViewItem:first];
    first.tabEnabled = NO;
    assert(tabs.selectedTabViewItem == second);
    first.tabEnabled = YES;

    NSTabViewController *controller = [[NSTabViewController alloc] init];
    controller.tabViewItems = @[first, second];
    controller.selectedTabViewItemIndex = 1;
    [controller loadView];
    assert(controller.tabView != nil);
    assert(controller.tabView.superview == controller.view);
    assert(controller.tabView.selectedTabViewItem == second);
    return 0;
}
