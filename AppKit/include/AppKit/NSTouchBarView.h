// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSSet.h>
#import <AppKit/NSEdgeInsets.h>
@class NSTouchBar, NSTouchBarItem, NSTouchBarItemTree, NSTouchBarLayout;
@class NSTouchBarItemContainerView, NSLayoutXAxisAnchor, NSMapTable, NSOrderedSet;
@interface NSTouchBarView : NSView <NSCoding> {
    NSTouchBarItemTree *_itemTree;
    NSMapTable *_itemsToViews;
    NSMapTable *_oldBarsToIdentifiers;
    NSMapTable *_newBarsToIdentifiers;
    NSArray *_visibleBars;
    NSArray *_arrangedViews;
    NSMutableSet *_detachedViews;
    NSOrderedSet *_centerViews;
    NSLayoutXAxisAnchor *_visualCenterAnchor;
    NSTouchBarLayout *_layoutManager;
    NSMapTable *_itemsToAttributes;
    double _defaultItemPadding;
    NSTouchBarItemContainerView *_itemChangingPositions;
    signed char _isMissingEscKeyReplacement;
    unsigned int _layingOutTouchBar:1, _suppressesTransitionAnimations:1;
    unsigned int _arrangedViewsNeedsUpdate:1, _isInCustomizationPalette:1;
    unsigned int _requiresTrueCenterLayout:1, _overlayRequiresTrueCenterLayout:1;
    signed char _requiresReducedMetricsCompression;
    CALayer *_clipIndicator;
    CALayer *_escIndicator;
    NSRect _contentRect;
}
- (instancetype)initWithFrame:(NSRect)frame;
@property double defaultItemPadding;
@property signed char isInCustomizationPalette;
@property (retain) NSArray *touchBars;
@property (copy) NSTouchBarItemTree *itemTree;
@property (readonly) NSLayoutXAxisAnchor *visualCenterXAnchor;
@property signed char allowsTransitionAnimations;
@property (readonly) signed char layingOutSubviews;
@property (getter=isMissingEscKeyReplacement) signed char missingEscKeyReplacement;
@property signed char requiresReducedMetricsCompression;
- (NSView *)newContainerViewForItem:(NSTouchBarItem *)item;
- (NSRect)rectForItem:(NSTouchBarItem *)item;
- (NSView *)hitTest:(NSPoint)point;
- (signed char)_isTouchInsideContent:(NSPoint)point;
- (signed char)shouldAnimateNextLayoutPass;
- (void)setShouldAnimateNextLayoutPass:(signed char)value;
- (void)withAnimationsSuppressed:(void (^)(void))block;
- (void)_refreshSubviews;
- (void)_updateArrangedViews;
- (void)layout;
- (void)updateLayer;
@end
