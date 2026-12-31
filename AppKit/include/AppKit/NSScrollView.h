// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSClipView.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSString.h>

@class NSClipView;
@class NSScrollView;
@class NSScroller;
@class NSRulerView;
@class _NSScrollViewLayoutHelper;
@class NSScrollingBehavior;
@class NSScrollerImpPair;
@class NSGestureRecognizer;
@class _NSScrollViewFloatingSubviewsContainerView;
@class _NSScrollViewFloatingDebugView;
@class _NSScrollViewRulerLineView;
@class _NSScrollViewMoreContentIndicatorView;
@class _NSScrollViewContentBackgroundView;
@class NSScrollViewMirrorView;
@class _NSDrawingHandlerView;
@class NSHashTable;
@class NSString;
@class NSScrollPocket;
@class NSMutableDictionary;
@class NSAppearance;
@class NSColor;
@protocol NSScrollViewDelegate <NSObject>
@optional
- (void)scrollView:(NSScrollView *)scrollView willMagnifyTo:(double)magnification;
- (void)scrollView:(NSScrollView *)scrollView didMagnifyTo:(double)magnification;
@end

typedef NS_ENUM(NSUInteger, NSBorderType) {
    NSNoBorder = 0,
    NSLineBorder = 1,
    NSBezelBorder = 2,
    NSGrooveBorder = 3
};

#ifndef PEARS_NS_SCROLLER_STYLE_DEFINED
#define PEARS_NS_SCROLLER_STYLE_DEFINED 1
typedef NS_ENUM(long long, NSScrollerStyle) {
    NSScrollerStyleLegacy = 0,
    NSScrollerStyleOverlay = 1
};
#endif

typedef NS_ENUM(long long, NSScrollElasticity) {
    NSScrollElasticityAutomatic = 0,
    NSScrollElasticityNone = 1,
    NSScrollElasticityAllowed = 2
};

FOUNDATION_EXPORT NSString * const NSScrollViewWillStartLiveScrollNotification;
FOUNDATION_EXPORT NSString * const NSScrollViewDidLiveScrollNotification;
FOUNDATION_EXPORT NSString * const NSScrollViewDidEndLiveScrollNotification;

// Tahoe 26.7 instance storage. Keep declarations in schema order: clients
// depend on the inherited NSView layout and these offsets.
@interface NSScrollView : NSView {
@private
    NSClipView *_contentView;
    NSClipView *_headerClipView;
    struct {
        unsigned long long :5;
        unsigned long long findBarPosition:2;
        unsigned long long predominantAxisScrolling:1;
        unsigned long long hContentElasticity:2;
        unsigned long long vContentElasticity:2;
        unsigned long long :1;
        unsigned long long findBarVisible:1;
        unsigned long long autoforwardsScrollWheelEvents:1;
        unsigned long long autohidesScrollers:1;
        unsigned long long :2;
        unsigned long long skipRemoveSuperviewCheck:1;
        unsigned long long :1;
        unsigned long long needsTile:1;
        unsigned long long hasVerticalRuler:1;
        unsigned long long hasHorizontalRuler:1;
        unsigned long long showRulers:1;
        unsigned long long :1;
        unsigned long long borderType:2;
        unsigned long long noDynamicScrolling:1;
        unsigned long long hScrollerStatus:1;
        unsigned long long vScrollerStatus:1;
        unsigned long long hScrollerRequired:1;
        unsigned long long vScrollerRequired:1;
    } _sFlags;
    NSScroller *_vScroller, *_hScroller;
    NSView *_cornerView;
    id _extraIvars;
    NSRulerView *_horizontalRuler, *_verticalRuler;
    double _hPageAmt, _vPageAmt, _hLineAmt, _vLineAmt;
    double _hThumbDestination, _vThumbDestination;
    NSEdgeInsets _contentInsets, _scrollerInsets;
    _NSScrollViewLayoutHelper *_baseContentAreaLayout;
    NSView *_findBarView;
    NSScrollingBehavior *_scrollingBehavior;
    NSScrollerImpPair *_scrollerImpPair;
    double _effectiveMagnification, _magnification, _minMagnification;
    double _maxMagnification, _magnificationLock;
    NSPoint _lastSmartMagnificationLocation;
    NSRect _lastSmartMagnificationRect;
    NSPoint _magnificationAnchorPoint;
    NSScrollView *_synchronizedSiblingHorizontal, *_synchronizedSiblingVertical;
    id<NSScrollViewDelegate> _delegate;
    NSArray *_pageAlignmentsHorizontal, *_pageAlignmentsVertical;
    _NSScrollViewFloatingSubviewsContainerView *_floatingSubviewsHorizontalContainer;
    _NSScrollViewFloatingSubviewsContainerView *_floatingSubviewsVerticalContainer;
    _NSScrollViewFloatingDebugView *_floatingDebugView;
    _NSScrollViewRulerLineView *_currentRulerLineView;
    id _mouseDownMonitor;
    NSSize _decelerationRate;
    _NSScrollViewMoreContentIndicatorView *_moreLeftContentIndicator;
    _NSScrollViewMoreContentIndicatorView *_moreRightContentIndicator;
    _NSScrollViewMoreContentIndicatorView *_topShadowView;
    _NSScrollViewMoreContentIndicatorView *_bottomShadowView;
    NSGestureRecognizer *_panGestureRecognizer;
    _NSScrollViewContentBackgroundView *_contentBackgroundView;
    NSScrollViewMirrorView *_mirrorView;
    _NSDrawingHandlerView *_betweenScrollersView;
    NSHashTable *_registeredNonInterferingAccessoryViews, *_backgroundViews;
    NSView *_viewForObservingBackgroundColor;
    double _topShadowTopInset, _topShadowMinimumRequiredContentYOffset;
    NSString *_axElementToken;
    NSScrollPocket *_topPocket, *_bottomPocket;
    NSMutableDictionary *_pocketContainerViews;
    long long _alwaysShownPocketEdges, _allowedPocketEdges, _topPocketStyle;
    long long _bottomPocketStyle, _titlebarBackgroundStyle;
    NSAppearance *_topPocketAppearance, *_bottomPocketAppearance;
    NSColor *_topPocketCaptureColor, *_bottomPocketCaptureColor;
    unsigned int _tilingContentView:1;
    unsigned int _inScrollGesture:1;
    unsigned int _hasAccessoryViewsInScrollerAreas:1;
    unsigned int _hasScrollOccurred:1;
    unsigned int _allowMagnification:1;
    unsigned int _suppressMagnificationUpdateFromBoundsChange:1;
    unsigned int _inMagnificationGesture:1;
    unsigned int _ignoreSynchronizedSiblings:1;
    unsigned int _delegateImplementsDidScroll:1;
    unsigned int _horizontalAxisScrollingMode:2;
    unsigned int _verticalAxisScrollingMode:2;
    unsigned int _stuntedForIB:1;
    unsigned int _automaticallyAdjustsContentInsets:1;
    unsigned int _haveCheckedForScrollerSizeMethodOverrides:1;
    unsigned int _useCompatibiltyScrollerWidthMethods:1;
    unsigned int _hasHorizontalMoreContentIndicators:2;
    unsigned int _inMagnificationAnimationCount:8;
    unsigned int _contentExtendsUnderHeader:1;
    unsigned int _isRegisteredWithWindowSectionController:1;
    unsigned int _hasTopShadowView:1;
    unsigned int _hasBottomShadowView:1;
    unsigned int _topPocketDisallowsColorSchemeAdaptivity:1;
    unsigned int _bottomPocketDisallowsColorSchemeAdaptivity:1;
    char __allowsAdditionalContentInsetsForCornerRadii;
    char __allowsContentUnderLegacyScrollers;
}

- (NSClipView *)contentView;
- (void)setContentView:(NSClipView *)contentView;
- (NSView *)documentView;
- (void)setDocumentView:(NSView *)documentView;
- (BOOL)hasVerticalScroller;
- (void)setHasVerticalScroller:(BOOL)flag;
- (BOOL)hasHorizontalScroller;
- (void)setHasHorizontalScroller:(BOOL)flag;
- (NSScroller *)verticalScroller;
- (void)setVerticalScroller:(NSScroller *)scroller;
- (NSScroller *)horizontalScroller;
- (void)setHorizontalScroller:(NSScroller *)scroller;
- (BOOL)autohidesScrollers;
- (void)setAutohidesScrollers:(BOOL)flag;
- (BOOL)autoforwardsScrollWheelEvents;
- (void)setAutoforwardsScrollWheelEvents:(BOOL)flag;
- (NSScrollerStyle)scrollerStyle;
- (void)setScrollerStyle:(NSScrollerStyle)style;
- (NSScrollElasticity)horizontalScrollElasticity;
- (void)setHorizontalScrollElasticity:(NSScrollElasticity)elasticity;
- (NSScrollElasticity)verticalScrollElasticity;
- (void)setVerticalScrollElasticity:(NSScrollElasticity)elasticity;
- (NSBorderType)borderType;
- (void)setBorderType:(NSBorderType)borderType;
- (NSColor *)backgroundColor;
- (void)setBackgroundColor:(NSColor *)color;
- (BOOL)drawsBackground;
- (void)setDrawsBackground:(BOOL)drawsBackground;
- (NSRect)documentVisibleRect;
- (NSSize)contentSize;
- (NSEdgeInsets)contentInset;
- (void)setContentInset:(NSEdgeInsets)insets;
- (BOOL)automaticallyAdjustsContentInsets;
- (void)setAutomaticallyAdjustsContentInsets:(BOOL)flag;
- (double)horizontalLineScroll;
- (void)setHorizontalLineScroll:(double)amount;
- (double)verticalLineScroll;
- (void)setVerticalLineScroll:(double)amount;
- (double)lineScroll;
- (void)setLineScroll:(double)amount;
- (double)horizontalPageScroll;
- (void)setHorizontalPageScroll:(double)amount;
- (double)verticalPageScroll;
- (void)setVerticalPageScroll:(double)amount;
- (double)pageScroll;
- (void)setPageScroll:(double)amount;
- (BOOL)scrollsDynamically;
- (void)setScrollsDynamically:(BOOL)flag;
- (BOOL)usesPredominantAxisScrolling;
- (void)setUsesPredominantAxisScrolling:(BOOL)flag;
- (NSEdgeInsets)contentInsets;
- (void)setContentInsets:(NSEdgeInsets)insets;
- (void)tile;
- (void)flashScrollers;
- (void)scrollClipView:(NSClipView *)clipView toPoint:(NSPoint)point;
- (void)reflectScrolledClipView:(NSClipView *)clipView;
- (void)_scrollScroller:(id)sender;
- (void)scrollPoint:(NSPoint)point;
- (BOOL)scrollRectToVisible:(NSRect)rect;
- (BOOL)allowsMagnification;
- (void)setAllowsMagnification:(BOOL)allowsMagnification;
- (double)magnification;
- (void)setMagnification:(double)magnification;
- (void)setMagnification:(double)magnification centeredAtPoint:(NSPoint)point;
- (double)minMagnification;
- (void)setMinMagnification:(double)magnification;
- (double)maxMagnification;
- (void)setMaxMagnification:(double)magnification;
- (id<NSScrollViewDelegate>)delegate;
- (void)setDelegate:(id<NSScrollViewDelegate>)delegate;
- (BOOL)hasHorizontalRuler;
- (void)setHasHorizontalRuler:(BOOL)flag;
- (BOOL)hasVerticalRuler;
- (void)setHasVerticalRuler:(BOOL)flag;
- (BOOL)isRulersVisible;
- (BOOL)rulersVisible;
- (void)setRulersVisible:(BOOL)flag;
- (NSRulerView *)horizontalRulerView;
- (void)setHorizontalRulerView:(NSRulerView *)rulerView;
- (NSRulerView *)verticalRulerView;
- (void)setVerticalRulerView:(NSRulerView *)rulerView;
- (void)_handleBoundsChangeForSubview:(NSView *)subview;
- (void)scrollWheel:(NSEvent *)event;
- (void)keyDown:(NSEvent *)event;
@end
