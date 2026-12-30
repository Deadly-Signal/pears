// SPDX-License-Identifier: MIT
// Exercise NSTabView item ownership, selection, and view switching.
#import <AppKit/NSTabView.h>

@interface TabViewFixtureDelegate : NSObject <NSTabViewDelegate>
@property (nonatomic) long long itemCountChanges;
@property (nonatomic) BOOL rejectsSelection;
@end

@implementation TabViewFixtureDelegate
- (BOOL)tabView:(NSTabView *)tabView shouldSelectTabViewItem:(NSTabViewItem *)item
{
    (void)tabView;
    (void)item;
    return !self.rejectsSelection;
}
- (void)tabViewDidChangeNumberOfTabViewItems:(NSTabView *)tabView
{
    (void)tabView;
    self.itemCountChanges++;
}
@end

int main(void)
{
    NSTabView *tabs = [[NSTabView alloc] initWithFrame:NSMakeRect(0, 0, 320, 200)];
    TabViewFixtureDelegate *delegate = [[TabViewFixtureDelegate alloc] init];
    tabs.delegate = delegate;
    NSTabViewItem *one = [[NSTabViewItem alloc] initWithIdentifier:@"one"];
    NSTabViewItem *two = [[NSTabViewItem alloc] initWithIdentifier:@"two"];
    NSView *oneView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSView *twoView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    one.view = oneView;
    two.view = twoView;
    [tabs addTabViewItem:one];
    [tabs insertTabViewItem:two atIndex:0];
    if (tabs.numberOfTabViewItems != 2 || tabs.selectedTabViewItem != one ||
        [tabs tabViewItemAtIndex:0] != two ||
        [tabs indexOfTabViewItemWithIdentifier:@"one"] != 1 ||
        delegate.itemCountChanges != 2 || one.tabView != tabs || two.tabView != tabs)
        return 1;
    [tabs selectTabViewItemAtIndex:0];
    if (tabs.selectedTabViewItem != two || twoView.superview != tabs ||
        oneView.superview != nil)
        return 2;
    [tabs selectNextTabViewItem:nil];
    if (tabs.selectedTabViewItem != one || oneView.superview != tabs)
        return 3;
    NSView *replacementView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 40, 40)];
    one.view = replacementView;
    if (oneView.superview != nil || replacementView.superview != tabs)
        return 4;
    delegate.rejectsSelection = YES;
    [tabs selectTabViewItem:two];
    if (tabs.selectedTabViewItem != one)
        return 5;
    delegate.rejectsSelection = NO;
    [tabs removeTabViewItem:one];
    if (tabs.numberOfTabViewItems != 1 || tabs.selectedTabViewItem != two ||
        replacementView.superview != nil || one.tabView != nil ||
        delegate.itemCountChanges != 3)
        return 6;
    [tabs selectTabViewItemAtIndex:-1];
    if (tabs.selectedTabViewItem != nil || twoView.superview != nil)
        return 7;
    tabs.tabViewItems = @[];
    NSTabViewItem *disabled = [[NSTabViewItem alloc] initWithIdentifier:@"disabled"];
    disabled.tabEnabled = NO;
    tabs.tabViewItems = @[disabled];
    return tabs.selectedTabViewItem == nil && disabled.tabView == tabs &&
        delegate.itemCountChanges == 5 ? 0 : 8;
}
