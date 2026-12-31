// SPDX-License-Identifier: MIT
#import <AppKit/NSTabBar.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSMutableArray.h>
#import <objc/message.h>
#include <math.h>

@implementation NSTabBar

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _tabBarViewItems = [[NSMutableArray alloc] init];
        _tabButtons = [[NSMutableArray alloc] init];
        _selectedTabButtonIndex = NSNotFound;
        _draggingTabButtonIndex = NSNotFound;
        _dragSourceIndex = NSNotFound;
        _dropIndex = NSNotFound;
        _fallbackSelectedTabButtonIndex = NSNotFound;
        _springLoadingTargetIndex = -1;
        _isDisabled = NO;
    }
    return self;
}

- (id<NSTabBarDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSTabBarDelegate>)delegate { _delegate = delegate; }
- (NSArray *)tabBarViewItems { return _tabBarViewItems; }
- (NSArray *)tabButtons { return _tabButtons; }
- (void)setTabBarViewItems:(NSArray<NSTabBarItem *> *)items
{
    [_tabBarViewItems removeAllObjects];
    for (id item in items) {
        if ([item isKindOfClass:[NSTabBarItem class]])
            [_tabBarViewItems addObject:item];
    }
    if (_tabBarViewItems.count == 0)
        _selectedTabButtonIndex = NSNotFound;
    else if (_selectedTabButtonIndex >= _tabBarViewItems.count)
        _selectedTabButtonIndex = _tabBarViewItems.count - 1;
    [self setNeedsLayout:YES];
}

- (NSUInteger)selectedTabButtonIndex { return _selectedTabButtonIndex; }
- (void)setSelectedTabButtonIndex:(NSUInteger)index
{
    if (index >= _tabBarViewItems.count || _selectionIsChanging)
        return;
    NSTabBarItem *item = _tabBarViewItems[index];
    if (item.hideTab)
        return;
    if ([_delegate respondsToSelector:@selector(tabBar:shouldSelectTabBarItem:)] &&
        ![_delegate tabBar:self shouldSelectTabBarItem:item])
        return;
    _selectionIsChanging = YES;
    _selectedTabButtonIndex = index;
    [self setNeedsLayout:YES];
    if ([_delegate respondsToSelector:@selector(tabBar:didSelectTabBarItem:)])
        [_delegate tabBar:self didSelectTabBarItem:item];
    _selectionIsChanging = NO;
}

- (signed char)isEnabled { return !_isDisabled; }
- (void)setEnabled:(signed char)value { _isDisabled = !value; }
- (signed char)shouldShowAddButton { return _shouldShowAddButton; }
- (void)setShouldShowAddButton:(signed char)value
{
    _shouldShowAddButton = value != 0;
    [self setNeedsLayout:YES];
}
- (signed char)useModalCollapsedLayout { return _useModalCollapsedLayout; }
- (void)setUseModalCollapsedLayout:(signed char)value
{
    _useModalCollapsedLayout = value != 0;
    [self setNeedsLayout:YES];
}

- (NSUInteger)indexOfTabBarViewItem:(NSTabBarItem *)item
{
    NSUInteger index = [_tabBarViewItems indexOfObjectIdenticalTo:item];
    return index == NSNotFound ? NSNotFound : index;
}

- (NSTabBarItem *)tabBarViewItemAtIndex:(NSUInteger)index
{
    return index < _tabBarViewItems.count ? _tabBarViewItems[index] : nil;
}

- (void)addTabBarViewItem:(NSTabBarItem *)item
{
    [self insertTabBarViewItem:item atIndex:_tabBarViewItems.count];
}

- (void)insertTabBarViewItem:(NSTabBarItem *)item atIndex:(NSUInteger)index
{
    if (item == nil || [self indexOfTabBarViewItem:item] != NSNotFound)
        return;
    index = MIN(index, _tabBarViewItems.count);
    [_tabBarViewItems insertObject:item atIndex:index];
    if (_selectedTabButtonIndex != NSNotFound && index <= _selectedTabButtonIndex)
        ++_selectedTabButtonIndex;
    else if (_selectedTabButtonIndex == NSNotFound && !item.hideTab)
        _selectedTabButtonIndex = index;
    [self setNeedsLayout:YES];
}

- (void)removeTabBarViewItem:(NSTabBarItem *)item
{
    NSUInteger index = [self indexOfTabBarViewItem:item];
    if (index != NSNotFound)
        [self removeTabBarViewItemAtIndex:index];
}

- (void)removeTabBarViewItemAtIndex:(NSUInteger)index
{
    if (index >= _tabBarViewItems.count)
        return;
    [_tabBarViewItems removeObjectAtIndex:index];
    if (_tabBarViewItems.count == 0)
        _selectedTabButtonIndex = NSNotFound;
    else if (_selectedTabButtonIndex > index)
        --_selectedTabButtonIndex;
    else if (_selectedTabButtonIndex == index)
        _selectedTabButtonIndex = MIN(index, _tabBarViewItems.count - 1);
    [self setNeedsLayout:YES];
}

- (void)moveTabBarViewItem:(NSTabBarItem *)item toIndex:(NSUInteger)index
{
    NSUInteger oldIndex = [self indexOfTabBarViewItem:item];
    if (oldIndex == NSNotFound || _tabBarViewItems.count == 0)
        return;
    index = MIN(index, _tabBarViewItems.count - 1);
    if (index == oldIndex)
        return;
    NSTabBarItem *heldItem = item;
    [_tabBarViewItems removeObjectAtIndex:oldIndex];
    [_tabBarViewItems insertObject:heldItem atIndex:index];
    if (_selectedTabButtonIndex == oldIndex)
        _selectedTabButtonIndex = index;
    else if (oldIndex < _selectedTabButtonIndex && index >= _selectedTabButtonIndex)
        --_selectedTabButtonIndex;
    else if (oldIndex > _selectedTabButtonIndex && index <= _selectedTabButtonIndex)
        ++_selectedTabButtonIndex;
    [self setNeedsLayout:YES];
    if ([_delegate respondsToSelector:@selector(tabBar:didMoveTabBarItem:toIndex:)])
        [_delegate tabBar:self didMoveTabBarItem:item toIndex:index];
}

- (void)selectTabBarViewItem:(NSTabBarItem *)item
{
    [self selectTabBarViewItem:item animated:NO];
}

- (void)selectTabBarViewItem:(NSTabBarItem *)item animated:(signed char)animated
{
    (void)animated;
    NSUInteger index = [self indexOfTabBarViewItem:item];
    if (index != NSNotFound)
        self.selectedTabButtonIndex = index;
}

- (NSTabBarItem *)visibleTabBarViewItemAtIndex:(NSUInteger)index
{
    NSUInteger visibleIndex = 0;
    for (NSTabBarItem *item in _tabBarViewItems) {
        if (item.hideTab)
            continue;
        if (visibleIndex++ == index)
            return item;
    }
    return nil;
}

- (NSRect)tabButtonFrameForItem:(NSTabBarItem *)item
{
    NSUInteger index = [self indexOfTabBarViewItem:item];
    if (index == NSNotFound || item.hideTab)
        return NSZeroRect;
    NSUInteger visibleIndex = 0;
    for (NSUInteger i = 0; i < index; ++i)
        if (!((NSTabBarItem *)_tabBarViewItems[i]).hideTab)
            ++visibleIndex;
    NSUInteger visibleCount = 0;
    for (NSTabBarItem *candidate in _tabBarViewItems)
        if (!candidate.hideTab)
            ++visibleCount;
    if (visibleCount == 0)
        return NSZeroRect;
    double width = _scrollViewContentWidth / (double)visibleCount;
    double x = self.bounds.origin.x + (double)visibleIndex * width -
        _firstButtonFrame.origin.x;
    if (_isStackingButtons && visibleCount > 1) {
        double overlap = MIN(24.0, width * 0.28);
        x -= (double)visibleIndex * overlap;
        width += overlap;
    }
    return NSMakeRect(x,
                      self.bounds.origin.y, width, self.bounds.size.height);
}

- (NSTabBarItem *)tabBarViewItemAtPoint:(NSPoint)point
{
    for (NSTabBarItem *item in _tabBarViewItems) {
        if (NSPointInRect(point, [self tabButtonFrameForItem:item]))
            return item;
    }
    return nil;
}

- (void)mouseDown:(NSEvent *)event
{
    if (_isDisabled)
        return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSTabBarItem *item = [self tabBarViewItemAtPoint:point];
    if (item != nil) {
        _dragSourceIndex = [self indexOfTabBarViewItem:item];
        _draggingTabButtonIndex = _dragSourceIndex;
        _mouseOffsetOnSelectedTab = point;
        _mouseLocationForDraggedTab = point;
        [self selectTabBarViewItem:item];
        return;
    }
    if (_shouldShowAddButton &&
        [_delegate respondsToSelector:@selector(tabBarDidClickAddButton:)])
        [_delegate tabBarDidClickAddButton:self];
}

- (void)mouseDragged:(NSEvent *)event
{
    if (_isDisabled || _dragSourceIndex >= _tabBarViewItems.count)
        return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    if (fabs(point.x - _mouseOffsetOnSelectedTab.x) < 8.0)
        return;
    _mouseLocationForDraggedTab = point;
    NSUInteger destination = _tabBarViewItems.count - 1;
    for (NSUInteger i = 0; i < _tabBarViewItems.count; ++i) {
        NSTabBarItem *candidate = _tabBarViewItems[i];
        NSRect frame = [self tabButtonFrameForItem:candidate];
        if (!candidate.hideTab && point.x < NSMidX(frame)) {
            destination = i;
            break;
        }
    }
    if (destination != _dragSourceIndex) {
        NSTabBarItem *dragged = _tabBarViewItems[_dragSourceIndex];
        [self moveTabBarViewItem:dragged toIndex:destination];
        _dragSourceIndex = destination;
        _draggingTabButtonIndex = destination;
    }
}

- (void)mouseUp:(NSEvent *)event
{
    (void)event;
    _draggingTabButtonIndex = NSNotFound;
    _dragSourceIndex = NSNotFound;
    _draggedTabButton = nil;
}

- (void)scrollWheel:(NSEvent *)event
{
    NSUInteger visibleCount = 0;
    for (NSTabBarItem *item in _tabBarViewItems)
        if (!item.hideTab)
            ++visibleCount;
    if (visibleCount == 0)
        return;
    double width = MAX(72.0, self.bounds.size.width / (double)visibleCount);
    double maximum = MAX(0.0, width * (double)visibleCount - self.bounds.size.width);
    _firstButtonFrame.origin.x = MIN(maximum, MAX(0.0,
        _firstButtonFrame.origin.x + event.scrollingDeltaX + event.scrollingDeltaY));
    // TODO: Connect this logical offset to a clipped scroll-view hierarchy when
    // the tab-button and NSScrollView subview implementations are available.
    [self setNeedsLayout:YES];
}

- (void)layout
{
    [super layout];
    _layoutBounds = self.bounds;
    NSUInteger visibleCount = 0;
    _numberOfPinnedTabs = 0;
    for (NSTabBarItem *item in _tabBarViewItems) {
        if (!item.hideTab)
            ++visibleCount;
        if (item.pinned && !item.hideTab)
            ++_numberOfPinnedTabs;
    }
    _numberOfTabsForLayout = visibleCount;
    _numberOfPinnedTabsForLayout = _numberOfPinnedTabs;
    double available = MAX(0.0, self.bounds.size.width -
        (_shouldShowAddButton ? MIN(32.0, self.bounds.size.width) : 0.0));
    double naturalWidth = (double)visibleCount * 120.0;
    _isStackingButtons = !_useModalCollapsedLayout && naturalWidth > available;
    double overlap = _isStackingButtons ? 24.0 : 0.0;
    double buttonWidth = visibleCount == 0 ? 0.0 :
        MAX(72.0, MIN(180.0, (available + overlap * (double)(visibleCount - 1)) /
            (double)visibleCount));
    _scrollViewContentWidth = buttonWidth * (double)visibleCount -
        overlap * (double)(visibleCount > 0 ? visibleCount - 1 : 0);
    _scrollViewContentWidth = MAX(available, _scrollViewContentWidth);
    double maximumOffset = MAX(0.0, _scrollViewContentWidth - available);
    _firstButtonFrame = NSMakeRect(MIN(maximumOffset, _firstButtonFrame.origin.x),
        self.bounds.origin.y, buttonWidth, self.bounds.size.height);
    _remainingWidthInTabBarAfterDividingEvenlyAmongButtons =
        MAX(0.0, available - buttonWidth * (double)visibleCount);
    // TODO: Match Tahoe's region-specific pinning stacks and animated selected-tab
    // expansion; this fallback only computes equal/overlapped item frames.
}

- (void)setNeedsLayout:(BOOL)needsLayout
{
    [super setNeedsLayout:needsLayout];
}

@end
