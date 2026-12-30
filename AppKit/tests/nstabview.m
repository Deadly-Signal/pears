// SPDX-License-Identifier: MIT
// Exercise NSTabView item ownership, selection, and view switching.
#import <AppKit/NSTabView.h>

@interface TabViewFixtureDelegate : NSObject <NSTabViewDelegate>
@property (nonatomic) long long itemCountChanges;
@property (nonatomic) BOOL rejectsSelection;
@property (nonatomic) long long willSelectCalls;
@property (nonatomic) long long didSelectCalls;
@property (nonatomic) long long shouldSelectCalls;
@property (nonatomic, strong) NSTabViewItem *lastWillSelect;
@property (nonatomic, strong) NSTabViewItem *lastDidSelect;
@property (nonatomic, strong) NSTabViewItem *nestedSelection;
@property (nonatomic, strong) NSTabViewItem *selectionWhenCountChanged;
@property (nonatomic) long long countSeenByDelegate;
@end

@implementation TabViewFixtureDelegate
- (BOOL)tabView:(NSTabView *)tabView shouldSelectTabViewItem:(NSTabViewItem *)item
{
    (void)tabView;
    (void)item;
    self.shouldSelectCalls++;
    return !self.rejectsSelection;
}
- (void)tabView:(NSTabView *)tabView willSelectTabViewItem:(NSTabViewItem *)item
{
    (void)tabView;
    self.willSelectCalls++;
    self.lastWillSelect = item;
    if (self.nestedSelection != nil) {
        NSTabViewItem *nested = self.nestedSelection;
        self.nestedSelection = nil;
        [tabView selectTabViewItem:nested];
    }
}
- (void)tabView:(NSTabView *)tabView didSelectTabViewItem:(NSTabViewItem *)item
{
    (void)tabView;
    self.didSelectCalls++;
    self.lastDidSelect = item;
}
- (void)tabViewDidChangeNumberOfTabViewItems:(NSTabView *)tabView
{
    self.itemCountChanges++;
    self.selectionWhenCountChanged = tabView.selectedTabViewItem;
    self.countSeenByDelegate = tabView.numberOfTabViewItems;
}
@end

int main(void)
{
    NSTabView *tabs = [[NSTabView alloc] initWithFrame:NSMakeRect(0, 0, 320, 200)];
    TabViewFixtureDelegate *delegate = [[TabViewFixtureDelegate alloc] init];
    tabs.delegate = delegate;
    NSTabViewItem *one = [[NSTabViewItem alloc] initWithIdentifier:@"one"];
    NSTabViewItem *two = [[NSTabViewItem alloc] initWithIdentifier:@"two"];
    [one _setTabState:0x123456789abcdef0ULL];
    if (one.tabState != 0x123456789abcdef0ULL)
        return 11;
    NSView *oneView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSView *twoView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    one.view = oneView;
    two.view = twoView;
    [tabs addTabViewItem:one];
    [tabs insertTabViewItem:two atIndex:0];
    NSTabViewItem *outOfRange = [[NSTabViewItem alloc] initWithIdentifier:@"out-of-range"];
    [tabs insertTabViewItem:outOfRange atIndex:-1];
    [tabs insertTabViewItem:outOfRange atIndex:3];
    if (tabs.numberOfTabViewItems != 2 || tabs.selectedTabViewItem != one ||
        [tabs tabViewItemAtIndex:0] != two ||
        [tabs indexOfTabViewItemWithIdentifier:@"one"] != 1 ||
        delegate.itemCountChanges != 2 || one.tabView != tabs || two.tabView != tabs ||
        outOfRange.tabView != nil)
        return 1;
    if (delegate.countSeenByDelegate != 2 ||
        delegate.selectionWhenCountChanged != one)
        return 24;
    NSRect plainContentRect = tabs.contentRect;
    if (plainContentRect.size.width < 0 || plainContentRect.size.height < 0 ||
        tabs.minimumSize.width < 0 || tabs.minimumSize.height < 0)
        return 18;
    NSSize shortLabelMinimum = tabs.minimumSize;
    one.label = @"A substantially longer tab label";
    NSSize longLabelMinimum = tabs.minimumSize;
    if (longLabelMinimum.width <= shortLabelMinimum.width ||
        longLabelMinimum.height != shortLabelMinimum.height)
        return 21;
    one.label = @"one";
    [tabs selectTabViewItemAtIndex:0];
    if (tabs.selectedTabViewItem != two || twoView.superview != tabs ||
        oneView.superview != nil || delegate.willSelectCalls != 1 ||
        delegate.didSelectCalls != 1 || delegate.shouldSelectCalls != 1 ||
        delegate.lastWillSelect != two ||
        delegate.lastDidSelect != two)
        return 2;
    [tabs selectNextTabViewItem:nil];
    if (tabs.selectedTabViewItem != one || oneView.superview != tabs)
        return 3;
    [tabs _keyboardNavigateToTabAtIndex:0];
    [tabs _keyboardNavigateToTabByDelta:1];
    [tabs _keyboardNavigateDoSelectOfFocusItem:nil];
    if (tabs.selectedTabViewItem != one)
        return 22;
    [tabs _keyboardNavigateToTabByDelta:-1];
    [tabs _keyboardNavigateDoSelectOfFocusItem:nil];
    if (tabs.selectedTabViewItem != two)
        return 23;
    NSTabViewItem *reentrantTarget = [[NSTabViewItem alloc] initWithIdentifier:@"reentrant"];
    [tabs addTabViewItem:reentrantTarget];
    delegate.nestedSelection = one;
    [tabs selectTabViewItem:two];
    if (tabs.selectedTabViewItem != one || delegate.shouldSelectCalls != 4)
        return 9;
    [tabs removeTabViewItem:reentrantTarget];
    tabs.controlSize = 2;
    tabs.controlTint = 4;
    if (tabs.controlSize != 2 || tabs.controlTint != 4)
        return 10;
    [tabs setNeedsDisplay:NO];
    tabs.needsLayout = NO;
    tabs.usesSegmentedControl = 1;
    if (!tabs.usesSegmentedControl || !tabs.needsDisplay || !tabs.needsLayout)
        return 19;
    tabs.usesSegmentedControl = 0;
    if (tabs.usesSegmentedControl)
        return 20;
    [tabs setNeedsDisplay:NO];
    tabs.tabPosition = 0x25;
    if (tabs.tabPosition != 5 || !tabs.needsDisplay || !tabs.needsLayout)
        return 12;
    tabs.tabPosition = 5;
    if (!tabs.needsDisplay || !tabs.needsLayout)
        return 13;
    [tabs setNeedsDisplay:NO];
    tabs.tabViewBorderType = 0x0b;
    if (tabs.tabViewBorderType != 3 || !tabs.needsDisplay || !tabs.needsLayout)
        return 14;
    tabs.tabViewType = 6;
    if (tabs.tabViewType != 6 || tabs.tabViewBorderType != 6)
        return 15;
    [tabs setNeedsDisplay:NO];
    tabs.needsLayout = NO;
    tabs.tabViewType = 0x100;
    if (tabs.tabViewType != 7 || tabs.tabViewBorderType != 7 ||
        !tabs.needsDisplay || !tabs.needsLayout)
        return 16;
    [tabs setNeedsDisplay:NO];
    tabs.needsLayout = NO;
    tabs.tabViewType = 7;
    if (tabs.needsDisplay || tabs.needsLayout)
        return 17;
    NSView *replacementView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 40, 40)];
    one.view = replacementView;
    if (oneView.superview != nil || replacementView.superview != tabs)
        return 4;
    delegate.rejectsSelection = YES;
    [tabs selectTabViewItem:two];
    if (tabs.selectedTabViewItem != one || delegate.willSelectCalls != 2 ||
        delegate.didSelectCalls != 1 || delegate.shouldSelectCalls != 5)
        return 5;
    delegate.rejectsSelection = NO;
    [tabs removeTabViewItem:one];
    if (tabs.numberOfTabViewItems != 1 || tabs.selectedTabViewItem != two ||
        replacementView.superview != nil || one.tabView != nil ||
        delegate.selectionWhenCountChanged != two ||
        delegate.countSeenByDelegate != 1 ||
        delegate.itemCountChanges != 3 || delegate.didSelectCalls != 2 ||
        delegate.lastDidSelect != two)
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
