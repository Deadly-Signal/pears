// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSToolbar.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSView.h>

@interface NSToolbarFlexibleSpaceItem : NSToolbarItem
+ (NSString *)itemIdentifier;
- (instancetype)init;
- (BOOL)isSpace;
- (NSSize)minSize;
- (NSSize)maxSize;
- (NSView *)view;
@end

@interface NSToolbarSpaceItem : NSToolbarItem
+ (NSString *)itemIdentifier;
- (instancetype)init;
- (BOOL)isSpace;
- (NSSize)minSize;
- (NSSize)maxSize;
- (NSView *)view;
@end

@interface NSToolbarSeparatorItem : NSToolbarItem
{
@private
    id _separatorItemReserved;
}
+ (NSString *)itemIdentifier;
- (instancetype)init;
- (NSView *)view;
@end

@interface NSToolbarItemBadge : NSObject
+ (instancetype)badgeWithCount:(NSUInteger)count;
+ (instancetype)badgeWithString:(NSString *)string;
+ (instancetype)indicator;
- (instancetype)initWithString:(NSString *)string;
@property (nonatomic, copy) NSString *string;
@property (nonatomic, strong) NSImage *image;
@property (nonatomic, copy) NSString *accessibilityDescription;
@end

@interface NSToolbarButton : NSButton
{
@private
    NSToolbarItem *_item;
    NSView *_focusRingView;
    SEL _primaryAction;
    SEL _alternateAction;
    NSString *_primaryToolTip;
    NSString *_alternateToolTip;
    NSString *_primaryTitle;
    NSString *_alternateTitle;
    signed char _showingRollover;
}
- (instancetype)initWithItem:(NSToolbarItem *)item;
@property (nonatomic, weak) NSView *focusRingView;
@property (nonatomic) BOOL showingRollover;
@end

@interface NSToolbarView : NSView
{
@private
    NSToolbar *_toolbar;
    id _clipIndicatorViewer;
    id _windowTitleView;
    id _lastEventProcessedForValidation;
    id _nextEventFromMonitor;
    id _localEventMonitor;
    NSMutableArray *_allItemViewers;
    NSMutableArray *_layoutViews;
    NSMutableArray *_clippedViews;
    id _leadingLayout;
    id _trailingLayout;
    NSMutableArray *_contentLayouts;
    NSMutableArray *_glassPlatters;
    id _glassContainer;
    NSToolbarItem *_dragSourceItem;
    long long _dragSourceItemViewerStartIndex;
    signed char _dragSourceItemShouldBeRemoved;
    NSToolbarItem *_dragDestinationItem;
    id _dragDestinationInsertionGapItem;
    long long _dragDestinationItemViewerStartIndex;
    NSPoint _dragDestinationLastPoint;
    id _dragDestinationValidInsertionIndexes;
    long long _layoutEnabledCount;
    double _sidebarDividerPosition;
    double _trailingSidebarDividerPosition;
    double _minimumSidebarWidth;
    double _minimumInspectorWidth;
    double _minimumInlineWindowTitleWidth;
    NSRect _preCustomizationFrame;
    NSToolbar *_savedToolbar;
    id _windowPriorFirstResponder;
    char *_delayedValidationCancel;
    unsigned long long _editingMode;
    unsigned int _tbvFlags;
    id __titleFont;
}
@property (nonatomic, weak) NSToolbar *toolbar;
- (void)layout;
- (void)removeToolbarItem:(NSToolbarItem *)item;
@end

@interface NSToolbarItemViewer : NSView
{
@private
    NSToolbarItem *_item;
    NSToolbarView *_toolbarView;
    id _labelStack;
    long long _priorityIndex;
    NSMutableArray *_activeConstraints;
    NSSize _maxViewerSize;
    NSSize _minViewerSize;
    NSSize _scalableMinIconSize;
    NSSize _scalableMaxIconSize;
    double _preferredTrailingPosition;
    double _widthRequiredForLabelLayout;
    NSToolbarView *_savedToolbarView;
    signed char _savedVisibility;
    NSView *_selectionWidget;
    NSMutableArray *_hiddenItemDecorationViews;
    id _portalView;
    id _panGR;
    id _toolTipsToItems;
    id _associatedPlatter;
    unsigned int _tbivFlags;
    id _badgeView;
}
- (instancetype)initWithItem:(NSToolbarItem *)item forToolbarView:(NSToolbarView *)view;
@property (nonatomic, readonly) NSToolbarItem *item;
@property (nonatomic, readonly, getter=isVisible) BOOL visible;
- (void)layout;
@end
