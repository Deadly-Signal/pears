// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <AppKit/NSTabViewItem.h>
#import <Foundation/NSArray.h>

@class NSFont;
@class NSLayoutConstraint;
@class NSTabView;
@protocol NSTabViewDelegate;

@protocol NSTabViewDelegate <NSObject>
@optional
- (BOOL)tabView:(NSTabView *)tabView shouldSelectTabViewItem:(NSTabViewItem *)item;
- (void)tabView:(NSTabView *)tabView willSelectTabViewItem:(NSTabViewItem *)item;
- (void)tabView:(NSTabView *)tabView didSelectTabViewItem:(NSTabViewItem *)item;
- (void)tabViewDidChangeNumberOfTabViewItems:(NSTabView *)tabView;
@end

// Tahoe 26 x86-64 ivar order and offsets are preserved exactly (0x218–0x2a0).
@interface NSTabView : NSView {
@private
    id _tabViewItems;
    NSTabViewItem *_selectedTabViewItem;
    NSFont *_font;
    struct { unsigned int tabViewBorderType : 3; unsigned int tabPosition : 5; unsigned int reserved : 24; } _typeFlags;
    signed char _allowTruncatedLabels;
    __weak id<NSTabViewDelegate> _delegate;
    signed char _tabViewUnusedBOOL1;
    signed char _drawsBackground;
    NSTabViewItem *_pressedTabViewItem;
    long long _endTabWidth;
    long long _maxOverlap;
    double _tabHeight;
    NSTabViewItem *_tabViewItemWithKeyView;
    NSView *_originalNextKeyView;
    NSLayoutConstraint *_tabViewMinimumSizeConstraint;
    struct { unsigned int shouldSelectTabViewItem : 1; unsigned int willSelectTabViewItem : 1; unsigned int didSelectTabViewItem : 1; unsigned int didChangeNumberOfTabViewItems : 1; unsigned int reserved : 28; } _delegateRespondTo;
    struct { unsigned int needsLayout : 1; unsigned int controlTint : 3; unsigned int controlSize : 2; unsigned int wiringNibConnections : 1; unsigned int wiringInteriorLastKeyView : 1; unsigned int originalNextKeyViewChanged : 1; unsigned int liveResizeSkippedResetToolTips : 1; unsigned int subviewsAddedForTabs : 1; unsigned int allowsPropertyChange : 1; unsigned int ownedByTabViewController : 1; unsigned int reserved : 19; } _flags;
    NSTabViewItem *_focusedTabViewItem;
    id _segmentedControl;
    void *_tabViewUnused2;
}

@property (nonatomic, readonly) NSTabViewItem *selectedTabViewItem;
@property (nonatomic, copy) NSArray<NSTabViewItem *> *tabViewItems;
@property (nonatomic, readonly) long long numberOfTabViewItems;
@property (nonatomic, weak) id<NSTabViewDelegate> delegate;
@property (nonatomic, strong) NSFont *font;
@property (nonatomic) unsigned long long controlSize;
@property (nonatomic) unsigned long long controlTint;
@property (nonatomic) unsigned long long tabViewType;
@property (nonatomic) unsigned long long tabPosition;
@property (nonatomic) unsigned long long tabViewBorderType;
@property (nonatomic) signed char allowsTruncatedLabels;
@property (nonatomic) signed char drawsBackground;
@property (nonatomic, readonly) NSRect contentRect;
@property (nonatomic, readonly) NSSize minimumSize;
@property (nonatomic) signed char usesSegmentedControl;

- (NSTabViewItem *)tabViewItemAtIndex:(long long)index;
- (long long)indexOfTabViewItem:(NSTabViewItem *)item;
- (long long)indexOfTabViewItemWithIdentifier:(id)identifier;
- (void)addTabViewItem:(NSTabViewItem *)item;
- (void)insertTabViewItem:(NSTabViewItem *)item atIndex:(long long)index;
- (void)removeTabViewItem:(NSTabViewItem *)item;
- (void)selectTabViewItem:(NSTabViewItem *)item;
- (void)selectTabViewItemAtIndex:(long long)index;
- (void)selectTabViewItemWithIdentifier:(id)identifier;
- (void)selectFirstTabViewItem:(id)sender;
- (void)selectLastTabViewItem:(id)sender;
- (void)selectNextTabViewItem:(id)sender;
- (void)selectPreviousTabViewItem:(id)sender;
- (void)_keyboardNavigateToTabAtIndex:(long long)index;
- (void)_keyboardNavigateToTabByDelta:(long long)delta;
- (void)_keyboardNavigateDoSelectOfFocusItem:(NSTabViewItem *)item;
- (void)takeSelectedTabViewItemFromSender:(id)sender;
@end
