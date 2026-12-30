// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@class NSColor;
@class NSMutableDictionary;
@class NSSplitView;

@protocol NSSplitViewDelegate <NSObject>
@optional
- (double)splitView:(NSSplitView *)splitView
    constrainMinCoordinate:(double)proposedMinimum ofSubviewAt:(long long)index;
- (double)splitView:(NSSplitView *)splitView
    constrainMaxCoordinate:(double)proposedMaximum ofSubviewAt:(long long)index;
- (double)splitView:(NSSplitView *)splitView
    constrainSplitPosition:(double)proposedPosition ofSubviewAt:(long long)index;
- (void)splitViewWillResizeSubviews:(NSSplitView *)splitView;
    - (void)splitViewDidResizeSubviews:(NSSplitView *)splitView;
    - (signed char)splitView:(NSSplitView *)splitView
        shouldHideDividerAtIndex:(long long)index;
- (NSRect)splitView:(NSSplitView *)splitView effectiveRect:(NSRect)rect
    forDrawnRect:(NSRect)drawnRect ofDividerAtIndex:(long long)index;
@end

typedef long long NSSplitViewDividerStyle;
enum {
    NSSplitViewDividerStyleThick = 1,
    NSSplitViewDividerStyleThin = 2,
    NSSplitViewDividerStylePaneSplitter = 3
};

@interface NSSplitView : NSView {
@private
    long long _dividerStyle;
    NSString *_autosaveName;
    __weak id _delegateValue;
    NSMutableArray *_lastAdjustmentArrangedViewFrames;
    double _lastAdjustmentDividerThickness;
    signed char _lastAdjustDividerOrientation;
    NSMutableArray *_originalArrangedViewProportionsDuringResizing;
    NSMutableArray *_arrangedViewIsResizable;
    NSArray *_stackConstraints;
    NSArray *_preferredSizeConstraints;
    NSArray *_fallbackSizeConstraints;
    NSMutableDictionary *_holdingPrioritiesByViewIndex;
    id _preferredArrangedSubviewThicknesses;
    NSMutableArray *_arrangedSubviews;
    NSView *_leadingOverlayView;
    NSView *_trailingOverlayView;
    NSView *_liveResizeAutoUncollapsedLeadingOverlayView;
    NSView *_liveResizeAutoUncollapsedTrailingOverlayView;
    id _leadingOverlayShadowView;
    id _trailingOverlayShadowView;
    NSView *_transientDraggingOperationUncollapsedView;
    NSMutableArray *_autocollapsedViews;
    NSMutableArray *_dividerViews;
    double _minimumSizeForInlineSidebars;
    long long _registeredTransientBehavior;
    NSMutableArray *_dividersNeedingResizeNotifications;
    id _leadingCollapsedInteractionsView;
    id _trailingCollapsedInteractionsView;
    unsigned long long _willResizeDelegateNotificationToken;
    unsigned long long _didResizeDelegateNotificationToken;
    id _trailingSidebarAdapter;
    id _proactivePeekParams;
    id _proactivePeekGetOutOfMyWayTimer;
    struct {
        unsigned int resizeSubviewsWithOldSizeIsBeingInvokedByViewWillDraw : 1;
        unsigned int resizeSubviewsWithOldSizeInvokedDelegate : 1;
        unsigned int warnedAboutInvalidArrangedViewFrames : 1;
        unsigned int warnedAboutInvalidArrangedViewOrder : 1;
        unsigned int delegateCursorOfDividerAtIndex : 1;
        unsigned int unarchiving : 1;
        unsigned int delayArrangedViewAdjustment : 1;
        unsigned int autosaveDelayed : 1;
        unsigned int shouldDelayAutosave : 1;
        unsigned int firstLogicalDividerIsHidden : 1;
        unsigned int lastLogicalDividerIsHidden : 1;
        unsigned int dividerColorSet : 1;
        unsigned int performingConstraintBasedPresentDividerDragResult : 1;
        unsigned int alwaysUseAlignmentRects : 1;
        unsigned int integralizeInUserSpace : 1;
        unsigned int splitViewControllerAllowsPropertyChange : 1;
        unsigned int splitViewOwnedBySplitViewController : 1;
        unsigned int doesNotArrangeAllSubviews : 1;
        unsigned int isVertical : 1;
        unsigned int isPaneSplitter : 1;
        unsigned int testingForOverlays : 1;
        unsigned int isSpringLoaded : 1;
        unsigned int showsOverlayMetrics : 1;
        unsigned int draggingDivider : 1;
        unsigned int finishedFirstUpdateConstraintsPass : 1;
        unsigned int animatesAutocollapses : 1;
        unsigned int currentlySpringLoading : 1;
        unsigned int explicitAutocollapseThicknessDisabled : 1;
        unsigned int needsSidebarProviderUpdate : 1;
        unsigned int hasProvidedSidebarToWindow : 1;
        unsigned int hasProvidedTrailingSidebarToWindow : 1;
        unsigned int proactivePeekGetOutOfMyWay : 1;
        unsigned int targetStateOfSidebarIsCollapsed : 1;
        unsigned int targetStateOfInspectorIsCollapsed : 1;
        unsigned int isSidebarTransient : 1;
        unsigned int isInspectorTransient : 1;
        unsigned int isMovingToNilWindow : 1;
        unsigned int isObservingOverlaidSidebar : 1;
        unsigned int isObservingOverlaidInspector : 1;
        unsigned int isObservingGeometryInWindow : 1;
    } _svFlags;
}

- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic, getter=isVertical) signed char vertical;
@property (nonatomic) NSSplitViewDividerStyle dividerStyle;
@property (nonatomic, copy) NSString *autosaveName;
@property (nonatomic, weak) id<NSSplitViewDelegate> delegate;
@property (nonatomic, readonly, copy) NSColor *dividerColor;
@property (nonatomic, readonly) double dividerThickness;
@property (nonatomic, readonly, copy) NSArray<NSView *> *arrangedSubviews;
- (void)setDividerColor:(NSColor *)color;
- (void)addArrangedSubview:(NSView *)subview;
- (void)insertArrangedSubview:(NSView *)subview atIndex:(long long)index;
- (void)removeArrangedSubview:(NSView *)subview;
- (signed char)arrangesAllSubviews;
- (void)setArrangesAllSubviews:(signed char)arranges;
- (void)adjustSubviews;
- (void)resizeSubviewsWithOldSize:(NSSize)oldSize;
- (double)positionOfDividerAtIndex:(long long)index;
- (NSRect)dividerRectAtIndex:(long long)index;
- (void)setPosition:(double)position ofDividerAtIndex:(long long)index;
- (double)minPossiblePositionOfDividerAtIndex:(long long)index;
- (double)maxPossiblePositionOfDividerAtIndex:(long long)index;
- (float)holdingPriorityForSubviewAtIndex:(long long)index;
- (void)setHoldingPriority:(float)priority forSubviewAtIndex:(long long)index;
- (void)setSubviews:(NSArray<NSView *> *)subviews;
- (signed char)isSubviewCollapsed:(NSView *)subview;
- (void)layout;
- (void)drawDividerInRect:(NSRect)rect;
- (NSView *)hitTest:(NSPoint)point;
- (void)mouseDown:(NSEvent *)event;
@end
