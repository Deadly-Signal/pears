// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSResponder.h>
#import <AppKit/NSAppearance.h>
#import <Foundation/NSGeometry.h>
#import <os/lock.h>

@class NSArray<ObjectType>;
@class NSWindow;
@class NSViewController;
@class NSMutableArray<ObjectType>;
@class _NSTrackingAreaViewHelper;
@class NSPSMatrix;
@class NSMutableSet<ObjectType>;
@class CALayer;
@class _NSBindingAdaptor;
@class NSMenu;
@class _NSViewLayoutAux;
@class _NSViewAnimator;
@class NSDictionary<KeyType, ObjectType>;
@class CIFilter;
@class NSShadow;
@class NSString;
@class NSBezierPath;
@class NSAppearance;
@class NSGraphicsContext;
@class NSColor;
@class NSViewCornerConfiguration;
@class NSViewCornerRadii;
@class NSTrackingArea;
@class NSGestureRecognizer;
@class NSCursor;
@protocol NSViewRoot;
@protocol NSContentStyle;

typedef NS_OPTIONS(NSUInteger, NSViewAutoresizingMask) {
    NSViewMinXMargin = 1UL << 0,
    NSViewWidthSizable = 1UL << 1,
    NSViewMaxXMargin = 1UL << 2,
    NSViewMinYMargin = 1UL << 3,
    NSViewHeightSizable = 1UL << 4,
    NSViewMaxYMargin = 1UL << 5
};

typedef NSInteger NSTrackingRectTag;

// Tahoe 26 x86-64 ivars are declared in order through offset 0x210 so runtime
// metadata and every subclass start position match the reference layout.
@interface NSView : NSResponder <NSAppearanceCustomization> {
@private
    _NSTrackingAreaViewHelper *_trackingAreaHelper;
    NSPSMatrix *_frameMatrix;
    __weak NSView *_superview;
    NSMutableSet *_dragTypes;
    id <NSViewRoot> _viewRoot;
    NSRect _frame;
    NSRect _bounds;
    NSArray<NSView *> *_subviews;
    CALayer *_layer;
    NSWindow *_window;
    struct __VFlags {
        unsigned int aboutToResize:1;
        unsigned int isOpaque:1;
        unsigned int unused3:5;
        unsigned int hasNotMessedWithIsFlipped:1;
        unsigned int ignoreHitTest:1;
        unsigned int unused4:1;
        unsigned int needsDisplayForBounds:1;
        unsigned int isFlipped:1;
        unsigned int removingWithoutInvalidation:1;
        unsigned int needsBoundsChangeNote:1;
        unsigned int boundsChangeNotesSuspended:1;
        unsigned int unused2:1;
        unsigned int needsFrameChangeNote:1;
        unsigned int frameChangeNotesSuspended:1;
        unsigned int canDrawSubviewsIntoLayer:1;
        unsigned int allowsVibrancy:2;
        unsigned int needsDisplay:1;
        unsigned int alwaysAllowVibrantBlendStyle:1;
        unsigned int autoresizeSubviews:1;
        unsigned int autosizing:6;
        unsigned int rotatedOrScaledFromBase:1;
        unsigned int rotatedFromBase:1;
    } _vFlags;
    struct {
        unsigned int _liveResizeActive:1;
        unsigned int _hidden:1;
        unsigned int _hiddenOrHasHiddenAncestor:1;
        unsigned int _focusRingType:2;
        unsigned int _drawWithTintWhenHidden:1;
        unsigned int _impactsWindowMoving:1;
        unsigned int _drawsOwnDescendants:1;
        unsigned int _drawnByAncestor:1;
        unsigned int _setFrameWillAutoInvalidate:1;
        unsigned int _revealoverComputationEnabled:1;
        unsigned int _revealoverComputationNeeded:1;
        unsigned int _revealoversWanted:1;
        unsigned int _hasDrawDelegate:1;
        unsigned int _ignoreForKeyViewLoop:1;
        unsigned int _searchingForKeyViewReplacement:1;
        unsigned int _wantsLayer:1;
        unsigned int _dontSuppressLayerAnimation:1;
        unsigned int _canDrawConcurrently:1;
        unsigned int _displayingForWindowDisplay:1;
        unsigned int _implementsViewWillDraw:1;
    } _atomicFlags;
    unsigned int _appkitManagesLayer:1;
    unsigned int _shouldRemoveAtEndOfAnimation:1;
    unsigned int _didLoseHiddenAncestor:1;
    unsigned int _didGainHiddenAncestor:1;
    unsigned int _hasDrawMatrix:1;
    unsigned int _detachingFromWindow:1;
    unsigned int _drawsNothing:1;
    unsigned int _registeredForGeometryInWindowDidChangeNotificationForInclusiveLayerDescendant:1;
    unsigned int _overridesNeedsDisplay:1;
    unsigned int _someDescendantMightOverrideNeedsDisplay:1;
    unsigned int _checkedIfWebFrameView:1;
    unsigned int _isWebFrameView:1;
    unsigned int _layersFrozenForTransplant:1;
    unsigned int _anyDescendantCanDrawConcurrently:1;
    unsigned int _layerContentsRedrawPolicy:3;
    unsigned int _layerContentsPlacement:4;
    unsigned int _vibrantBlendingStyleForSubtree:2;
    unsigned int _cachedEffectiveVibrantBlendingStyle:2;
    unsigned int _isOpenGLBased:1;
    unsigned int _acceptsIndirectTouches:1;
    unsigned int _acceptsDirectTouches:1;
    unsigned int _wantsRestingTouches:1;
    unsigned int _liveAnimationActive:1;
    unsigned int _automaticFocusRingDisabled:1;
    unsigned int _requestedExtraUpdateConstraints:1;
    unsigned int _layoutIsClean:1;
    unsigned int _subviewLayoutIsClean:1;
    unsigned int _layingOutFromConstraints:1;
    unsigned int _hasInvalidRestorableState:1;
    unsigned int _hasEverHadInvalidRestorableState:1;
    unsigned int _layoutFlushingDisabled:1;
    unsigned int _contentSizeConstraintsAreClean:1;
    unsigned int _constraintsAreClean:1;
    unsigned int _subviewLayoutConstraintsAreClean:1;
    unsigned int _wantsBestResolutionOpenGLSurface:2;
    unsigned int _hasInputContext:1;
    unsigned int _checkedForInputContext:1;
    unsigned int _supportsDirectLayerContentsCache:2;
    unsigned int _animatingFrameSize:1;
    unsigned int _hasIncompatibleAppearanceOverride:1;
    unsigned int _dontArchiveAsSubview:1;
    unsigned int _usesPointIntegralizationForLayout:1;
    unsigned int _hasCanDrawSubviewsIntoLayerAncestor:1;
    unsigned int _hasAutoCanDrawSubviewsIntoLayer:1;
    unsigned int _needsDisplayInRectNotificationsCount:11;
    unsigned int _overridesViewLayout:1;
    unsigned int _overridesResizeSubviewsWithOldSize:1;
    unsigned int _overridesBaselineOffsetsAtSize:1;
    unsigned int _overridesWillUpdateConstraintsForSubtree:1;
    unsigned int _layingOut:1;
    unsigned int _hasAutoSetWantsLayer:1;
    unsigned int _backgroundFiltersUseCIFilter:1;
    unsigned int _contentFiltersUseCIFilter:1;
    unsigned int _compositingFilterIsCIFilter:1;
    unsigned int _layerUsesCIFilter:1;
    unsigned int _hasSuspendedWindowServerLayerHosting:1;
    unsigned int _clipsToBounds:1;
    unsigned int _willInvalidateFocus:1;
    unsigned int _hasAccessibilityUIElementSpecifier:1;
    unsigned int _isScrolling:1;
    unsigned int _hasCachedVisibleRect:1;
    unsigned int _descendantHasCachedVisibleRect:1;
    unsigned int _isMagnifying:1;
    unsigned int _gesturesEnabled:1;
    unsigned int _excludeSubviewsInCacheDisplayInRect:1;
    unsigned int _hasVibrancyFilter:1;
    unsigned int _isInclusiveLayerBacked:1;
    unsigned int _setBackgroundColor:1;
    unsigned int _deferredNeedsDisplay:1;
    unsigned int _enumeratingGeometryInWindowSensitiveSubviewsCount:4;
    unsigned int _needsZOrderDidChangeNotificationCount:4;
    unsigned int _userInterfaceLayoutDirection:2;
    unsigned int _userInterfaceLayoutDirectionPropagatesToDescendants:1;
    unsigned int _descendantCount:20;
    unsigned int _zOrder:20;
    unsigned int _enumeratingSubviewsCount:6;
    unsigned int _hasCachedEffectiveContentStyle:1;
    unsigned int _horizontalContentSizeConstraintActive:1;
    unsigned int _verticalContentSizeConstraintActive:1;
    unsigned int _needsUpdateVibrancy:1;
    unsigned int _needsUpdateVibrancyBelow:1;
    unsigned int _nextKeyViewRefCount:14;
    unsigned int _previousKeyViewRefCount:14;
    unsigned int _isVisibleRect:1;
    unsigned int _menuWasSet:1;
    unsigned int _hasToolTip:1;
    unsigned int _cachedEffectiveAppearanceIsValid:1;
    unsigned int _allowsGroupBlending:1;
    unsigned int _inNonRootLayerBackedWindow:1;
    unsigned int _hasObservationTrackingDictionary:1;
    unsigned int _isObservingEffectiveCornerConfiguration:1;
    unsigned int _cachedIsFlipped:1;
    os_unfair_lock _atomicFlagsLock;
    os_unfair_lock _atomicPropertiesLock;
    unsigned int _userInterfaceItemIdentifierInternalNumber;
    unsigned int _layoutTransactionSeed;
    unsigned int _needsGeometryInWindowDidChangeNotificationCount;
    NSMutableSet *_geometryInWindowSensitiveSubviews;
    NSRect _cachedVisibleRect;
    _NSBindingAdaptor *_bindingAdaptor;
    NSMenu *_menu;
    _NSViewLayoutAux *_layoutAux;
    NSRect _errorOffsets;
    _NSViewAnimator *_animator;
    NSDictionary *_animationsDictionary;
    double _alphaValue;
    NSArray *_contentFilters;
    NSArray *_backgroundFilters;
    CIFilter *_compositingFilter;
    NSShadow *_shadow;
    NSString *_userInterfaceItemIdentifier;
    NSBezierPath *_clipPath;
    void (^_updateLayerHandler)(void);
    NSAppearance *_cachedEffectiveAppearance;
    id <NSContentStyle> _contentStyle;
    id <NSContentStyle> _cachedEffectiveContentStyle;
    double _cornerRadius;
#ifdef PEARS_NSView_BACKGROUND_COLOR_SHADOWED
    // Tahoe subclasses NSClipView and NSTableRowView each declare their own
    // _backgroundColor slot. Keep this superclass slot with a private spelling
    // while those subclass interfaces are compiled.
    NSColor *_NSViewBackgroundColor;
#else
    NSColor *_backgroundColor;
#endif
    NSRect _preparedContentRect;
    NSRect _committedPreparedContentRect;
    NSViewController *_viewController;
    NSMutableArray *_gestureRecognizers;
    NSView *_ancestorWithLayerForLastLayerGeometryUpdate;
    id <NSObject> _antialiasThresholdChangedNotificationObserver;
    NSArray *_drawingCalloutDependencyContexts;
}
- (instancetype)initWithFrame:(NSRect)frame;
- (void)setBounds:(NSRect)bounds;
- (void)setBoundsOrigin:(NSPoint)origin;
- (void)setBoundsSize:(NSSize)size;
- (void)setFrame:(NSRect)frame;
- (void)setFrameOrigin:(NSPoint)origin;
- (void)setFrameSize:(NSSize)size;
@property (nonatomic) BOOL postsFrameChangedNotifications;
@property (nonatomic) BOOL postsBoundsChangedNotifications;
- (BOOL)isFlipped;
- (NSPoint)convertPoint:(NSPoint)point toView:(NSView *)view;
- (NSPoint)convertPoint:(NSPoint)point fromView:(NSView *)view;
- (NSTrackingRectTag)addTrackingRect:(NSRect)rect owner:(id)owner
                            userData:(void *)userData assumeInside:(BOOL)assumeInside;
- (void)removeTrackingRect:(NSTrackingRectTag)tag;
- (void)addTrackingArea:(NSTrackingArea *)trackingArea;
- (void)removeTrackingArea:(NSTrackingArea *)trackingArea;
@property (nonatomic, readonly, copy) NSArray<NSTrackingArea *> *trackingAreas;
- (void)updateTrackingAreas;
- (void)resetCursorRects;
- (void)addCursorRect:(NSRect)rect cursor:(NSCursor *)cursor;
- (void)removeCursorRect:(NSRect)rect cursor:(NSCursor *)cursor;
- (void)cursorUpdate:(NSEvent *)event;
- (void)mouseMoved:(NSEvent *)event;
- (BOOL)mouse:(NSPoint)point inRect:(NSRect)rect;
- (BOOL)isMouseInside;
- (NSRect)convertRect:(NSRect)rect toView:(NSView *)view;
- (NSRect)convertRect:(NSRect)rect fromView:(NSView *)view;
- (NSSize)convertSize:(NSSize)size toView:(NSView *)view;
- (NSSize)convertSize:(NSSize)size fromView:(NSView *)view;
- (NSRect)centerScanRect:(NSRect)rect;
- (NSView *)hitTest:(NSPoint)point;
- (void)addGestureRecognizer:(NSGestureRecognizer *)gestureRecognizer;
- (void)removeGestureRecognizer:(NSGestureRecognizer *)gestureRecognizer;
@property (nonatomic, readonly, copy) NSArray<NSGestureRecognizer *> *gestureRecognizers;
- (BOOL)isDescendantOf:(NSView *)view;
@property (nonatomic) BOOL ignoresMouseEvents;
- (NSView *)nextKeyView;
- (void)setNextKeyView:(NSView *)view;
- (NSView *)previousKeyView;
- (NSView *)nextValidKeyView;
- (NSView *)previousValidKeyView;
- (NSSize)intrinsicContentSize;
- (void)invalidateIntrinsicContentSize;
- (void)_intrinsicContentSizeInvalidatedForChildView:(NSView *)view;
- (BOOL)needsUpdateConstraints;
- (void)setNeedsUpdateConstraints:(BOOL)needsUpdateConstraints;
- (void)updateConstraints;
- (void)updateConstraintsForSubtreeIfNeeded;
- (NSSize)fittingSize;
@property (nonatomic) long long userInterfaceLayoutDirection;
@property (nonatomic, readonly) NSRect frame;
@property (nonatomic, readonly) NSRect bounds;
@property (nonatomic, readonly) NSRect visibleRect;
@property (nonatomic) double alphaValue;
@property (nonatomic) BOOL clipsToBounds;
@property (nonatomic, getter=isHidden) BOOL hidden;
@property (nonatomic, readonly, getter=isHiddenOrHasHiddenAncestor) BOOL hiddenOrHasHiddenAncestor;
@property (nonatomic) NSUInteger autoresizingMask;
@property (nonatomic, readonly, weak) NSWindow *window;
@property (nonatomic, readonly, weak) NSView *superview;
@property (nonatomic, readonly, copy) NSArray<NSView *> *subviews;
@property (nonatomic) double cornerRadius;
- (NSViewCornerConfiguration *)_cornerConfiguration;
- (NSViewCornerRadii *)_effectiveCornerRadii;
- (void)setCornerConfiguration:(NSViewCornerConfiguration *)configuration;
- (void)_setCornerRadius:(double)radius;
- (void)_viewDidChangeEffectiveCornerRadii;
- (void)drawRect:(NSRect)dirtyRect;
- (void)setNeedsDisplay:(BOOL)needsDisplay;
- (void)setNeedsDisplayInRect:(NSRect)rect;
- (BOOL)needsDisplay;
- (BOOL)needsLayout;
- (void)setNeedsLayout:(BOOL)needsLayout;
- (BOOL)wantsLayer;
- (void)setWantsLayer:(BOOL)wantsLayer;
- (CALayer *)layer;
- (void)setLayer:(CALayer *)layer;
- (void)pearsUpdateLayerGeometry;
- (void)pearsUpdateLayerCorners;
- (void)displayIfNeeded;
- (void)displayRectIgnoringOpacity:(NSRect)rect inContext:(NSGraphicsContext *)context;
- (BOOL)autoresizesSubviews;
- (void)setAutoresizesSubviews:(BOOL)autoresizesSubviews;
- (void)display;
- (void)addSubview:(NSView *)view;
- (void)sortSubviewsUsingFunction:(NSComparisonResult (*)(id, id, void *))compare
                          context:(void *)context;
- (void)removeFromSuperview;
- (NSView *)viewWithTag:(NSInteger)tag;
@property (nonatomic, copy) NSString *toolTip;
// View lifecycle and display hooks that subclasses override.
- (void)layout;
- (void)resizeSubviewsWithOldSize:(NSSize)oldSize;
- (void)resizeWithOldSuperviewSize:(NSSize)oldSize;
- (void)renewGState;
- (void)viewDidChangeEffectiveAppearance;
- (void)effectiveAppearanceDidChange;
@property (nonatomic, strong) NSAppearance *appearance;
@property (nonatomic, readonly, strong) NSAppearance *effectiveAppearance;
- (void)viewDidMoveToWindow;
- (void)viewDidChangeBackingProperties;
- (void)viewWillMoveToWindow:(NSWindow *)window;
- (void)viewDidHide;
- (void)viewDidUnhide;
- (void)_windowChangedKeyState;
- (void)_viewDidChangeEffectiveCornerRadii;
@end
