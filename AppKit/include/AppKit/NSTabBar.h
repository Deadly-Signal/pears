// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <AppKit/NSTabBarItem.h>
#import <Foundation/NSArray.h>

@class NSMapTable;
@class NSEvent;
@class NSScrollView;
@class NSTrackingArea;

NS_ASSUME_NONNULL_BEGIN

@class NSTabBar;
@protocol NSTabBarDelegate <NSObject>
@optional
- (BOOL)tabBar:(NSTabBar *)tabBar shouldSelectTabBarItem:(NSTabBarItem *)item;
- (void)tabBar:(NSTabBar *)tabBar didSelectTabBarItem:(NSTabBarItem *)item;
- (void)tabBar:(NSTabBar *)tabBar didMoveTabBarItem:(NSTabBarItem *)item toIndex:(NSUInteger)index;
- (void)tabBar:(NSTabBar *)tabBar didCloseTabBarItem:(NSTabBarItem *)item;
- (void)tabBarDidClickAddButton:(NSTabBar *)tabBar;
@end

// Tahoe 26 x86-64 ivars retain the class-dump order and offsets.
@interface NSTabBar : NSView {
@private
    NSTrackingArea *_trackingArea;
    id _tabButtonUnderMouse;
    NSScrollView *_scrollView;
    id _leadingScrollViewConstraint;
    NSView *_scrollViewDocumentView;
    NSView *_tabContainer;
    NSMutableArray *_tabBarViewItems;
    NSMutableArray *_tabButtons;
    NSMapTable *_tabBarViewItemsToTabButtons;
    NSMapTable *_tabBarViewItemsToTabSeparators;
    NSUInteger _selectedTabButtonIndex;
    NSUInteger _draggingTabButtonIndex;
    NSUInteger _firstInsertedTabButtonIndex;
    id _draggedTabButton;
    NSPoint _mouseOffsetOnSelectedTab;
    NSPoint _mouseLocationForDraggedTab;
    NSUInteger _dragSourceIndex;
    NSUInteger _dropIndex;
    NSUInteger _fallbackSelectedTabButtonIndex;
    NSRect _layoutBounds;
    NSRect _firstButtonFrame;
    double _remainingWidthInTabBarAfterDividingEvenlyAmongButtons;
    double _scrollViewContentWidth;
    NSUInteger _numberOfTabsForLayout;
    NSUInteger _stackingRegions;
    double _edgeScrollingFactor;
    double _titleScrollingFactor;
    double _selectedButtonSlowingFactor;
    double _slowingDistance;
    NSView *_backgroundView;
    id _backdropLayer;
    NSView *_backgroundColorView;
    id _topBorderSeparatorView;
    NSView *_glassTrackView;
    NSUInteger _numberOfPinnedTabs;
    NSUInteger _numberOfPinnedTabsForLayout;
    double _timeOfLastHoveredIndexChange;
    NSUInteger _lastHoveredIndexWhileWaitingForReorderingToKickIn;
    id _placeholderTabForEmptyUnpinnedRegion;
    NSView *_externalNextKeyView;
    NSView *_firstKeyView;
    NSView *_lastKeyView;
    __weak id<NSTabBarDelegate> _delegate;
    __weak id _buttonThatSyncsWithPlaceholderTabInEmptyUnpinnedRegion;
    NSView *_createTabButton;
    long long _springLoadingTargetIndex;
    unsigned int _didLayOutAfterMovingToWindow:1;
    unsigned int _isDraggingInPinningRegion:1;
    unsigned int _mustDragExtraDistanceToReorder:1;
    unsigned int _needsWindowChangedKeyStateAfterMove:1;
    unsigned int _isDisabled:1;
    unsigned int _forcesActiveWindowState:1;
    unsigned int _shouldShowAddButton:1;
    unsigned int _isStackingButtons:1;
    unsigned int _selectedButtonIsDetached:1;
    unsigned int _hideWindowAfterDetachingOnlyTab:1;
    unsigned int _selectionIsChanging:1;
    unsigned int _isInteractivelyClosingTabs:1;
    unsigned int _isScrollingToRevealAddedTab:1;
    unsigned int _useModalCollapsedLayout:1;
    unsigned int _didScheduleAnimatedLayout:1;
}
@property (nonatomic, weak, nullable) id<NSTabBarDelegate> delegate;
@property (nonatomic, copy) NSArray<NSTabBarItem *> *tabBarViewItems;
@property (nonatomic, readonly) NSArray *tabButtons;
@property (nonatomic) NSUInteger selectedTabButtonIndex;
@property (nonatomic, getter=isEnabled) signed char enabled;
@property (nonatomic) signed char shouldShowAddButton;
@property (nonatomic) signed char useModalCollapsedLayout;
- (void)addTabBarViewItem:(NSTabBarItem *)item;
- (void)insertTabBarViewItem:(NSTabBarItem *)item atIndex:(NSUInteger)index;
- (void)removeTabBarViewItem:(NSTabBarItem *)item;
- (void)removeTabBarViewItemAtIndex:(NSUInteger)index;
- (void)moveTabBarViewItem:(NSTabBarItem *)item toIndex:(NSUInteger)index;
- (void)selectTabBarViewItem:(NSTabBarItem *)item;
- (void)selectTabBarViewItem:(NSTabBarItem *)item animated:(signed char)animated;
- (NSTabBarItem *)tabBarViewItemAtIndex:(NSUInteger)index;
- (NSUInteger)indexOfTabBarViewItem:(NSTabBarItem *)item;
- (NSTabBarItem * _Nullable)visibleTabBarViewItemAtIndex:(NSUInteger)index;
- (NSRect)tabButtonFrameForItem:(NSTabBarItem *)item;
- (NSTabBarItem * _Nullable)tabBarViewItemAtPoint:(NSPoint)point;
- (void)mouseDown:(NSEvent *)event;
- (void)layout;
@end

NS_ASSUME_NONNULL_END
