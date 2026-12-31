// SPDX-License-Identifier: MIT
#import <AppKit/NSView.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSAppearance.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSString.h>
#import <AppKit/NSViewCornerConfiguration.h>
#import <AppKit/NSCursor.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSTrackingArea.h>
#import <AppKit/NSGestureRecognizer.h>
#import <AppKit/NSDesktopConstants.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include "window/view_coordinates.h"
#include "window/ws_window_backend.h"
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

@interface NSWindow (PearsAutomaticKeyViewLookup)
- (NSView *)pearsAutomaticKeyViewFollowingView:(NSView *)view backwards:(BOOL)backwards;
- (void)recalculateKeyViewLoop;
@end

@interface NSView (PearsKeyViewAbility)
- (BOOL)canBecomeKeyView;
@end

static char PearsViewHiddenKey;
static char PearsViewAutoresizingMaskKey;
static char PearsViewTrackingRectsKey;
static char PearsViewPostsFrameChangesKey;
static char PearsViewPostsBoundsChangesKey;
static char PearsViewTrackingAreasKey;
static char PearsViewGestureRecognizersKey;
static char PearsTrackingAreaTagKey;
static char PearsTrackingAreaWindowKey;
static char PearsViewToolTipKey;
static char PearsViewIntrinsicSizeInvalidKey;
static char PearsViewConstraintsDirtyKey;
static char PearsViewConstraintsUpdatingKey;
static char PearsViewCornerConfigurationKey;
static char PearsViewEffectiveCornerRadiiKey;
static char PearsViewManagedLayerKey;
static char PearsViewBackingObserverKey;
static char PearsViewDirtyRectKey;
static char PearsViewAppearanceKey;
static char PearsViewAppearancePropagationKey;
static char PearsViewCursorRectsKey;
static long long PearsNextTrackingRectTag;
static NSMapTable *PearsViewNextKeyViews;
static NSMapTable *PearsViewPreviousKeyViews;

static BOOL PearsViewIsEnabledForKeyLoop(NSView *view)
{
    SEL selector = @selector(isEnabled);
    if (![view respondsToSelector:selector])
        return YES;
    BOOL (*invoke)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
    return invoke(view, selector);
}

static BOOL PearsViewFullKeyboardAccessEnabled(void)
{
    // TODO: Read the effective system preference domain rather than only the
    // app-visible defaults keys when the preference bridge is implemented.
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    return [defaults boolForKey:@"NSFullKeyboardAccessEnabled"] ||
        [defaults integerForKey:@"AppleKeyboardUIMode"] >= 2;
}

// Diagnostics are intentionally opt-in and avoid changing NSView's measured
// instance layout. Set PEARS_APPKIT_VIEW_DIAGNOSTICS to any nonempty value.
static void PearsViewDiagnostic(const char *message)
{
    const char *enabled = getenv("PEARS_APPKIT_VIEW_DIAGNOSTICS");
    if (enabled == NULL || enabled[0] == '\0' || message == NULL)
        return;
    (void)fprintf(stderr, "AppKit NSView: %s\n", message);
}

static NSMapTable *PearsViewKeyViewMap(BOOL previous, BOOL create)
{
    @synchronized ([NSView class]) {
        if (previous) {
            if (PearsViewPreviousKeyViews == nil && create)
                PearsViewPreviousKeyViews = [NSMapTable weakToWeakObjectsMapTable];
            return PearsViewPreviousKeyViews;
        }
        if (PearsViewNextKeyViews == nil && create)
            PearsViewNextKeyViews = [NSMapTable weakToWeakObjectsMapTable];
        return PearsViewNextKeyViews;
    }
}

@interface PearsViewTrackingRect : NSObject
@property (nonatomic) NSTrackingRectTag tag;
@property (nonatomic) NSRect rect;
@property (nonatomic, weak) id owner;
@property (nonatomic) void *userData;
@property (nonatomic) BOOL inside;
@property (nonatomic) uint32_t registeredWindowIdentifier;
@end
@implementation PearsViewTrackingRect
@end

@interface PearsViewCursorRect : NSObject
@property (nonatomic) NSRect rect;
@property (nonatomic, strong) NSCursor *cursor;
@end
@implementation PearsViewCursorRect
@end

@interface NSEvent (PearsTrackingEventWindow)
- (void)pearsSetWindow:(NSWindow *)window;
@end

@interface NSView (PearsTrackingRectDispatch)
- (void)pearsUpdateTrackingRectsForEvent:(NSEvent *)event;
@end

@interface NSObject (PearsTrackingCallbacks)
- (void)mouseEntered:(NSEvent *)event;
- (void)mouseExited:(NSEvent *)event;
@end

static NSMutableArray *PearsViewTrackingRects(NSView *view, BOOL create)
{
    @synchronized (view) {
        NSMutableArray *rects = objc_getAssociatedObject(view, &PearsViewTrackingRectsKey);
        if (rects == nil && create) {
            rects = [[NSMutableArray alloc] init];
            objc_setAssociatedObject(view, &PearsViewTrackingRectsKey, rects,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return rects;
    }
}

static NSMutableArray *PearsViewTrackingAreas(NSView *view, BOOL create)
{
    @synchronized (view) {
        NSMutableArray *areas = objc_getAssociatedObject(view, &PearsViewTrackingAreasKey);
        if (areas == nil && create) {
            areas = [[NSMutableArray alloc] init];
            objc_setAssociatedObject(view, &PearsViewTrackingAreasKey, areas,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return areas;
    }
}

@interface NSTrackingArea (PearsTrackingAreaState)
- (BOOL)isEnabled;
- (void)setEnabled:(BOOL)enabled;
- (BOOL)pearsIsInside;
- (void)pearsSetInside:(BOOL)inside;
@end

@interface NSView (PearsTrackingAreaDispatch)
- (void)pearsDispatchTrackingAreasForEvent:(NSEvent *)event;
@end

static void PearsViewDispatchGestureEvent(NSView *view, NSEvent *event, SEL selector)
{
    for (NSGestureRecognizer *recognizer in view.gestureRecognizers) {
        if (!recognizer.isEnabled || ![recognizer respondsToSelector:selector])
            continue;
        ((void (*)(id, SEL, id))objc_msgSend)(recognizer, selector, event);
    }
}

static BOOL PearsRectContainsPoint(NSRect rect, NSPoint point)
{
    if (!isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        !isfinite(point.x) || !isfinite(point.y) || rect.size.width <= 0.0 ||
        rect.size.height <= 0.0)
        return NO;
    return point.x >= rect.origin.x && point.y >= rect.origin.y &&
        point.x < rect.origin.x + rect.size.width &&
        point.y < rect.origin.y + rect.size.height;
}

static uint32_t PearsViewWindowIdentifier(NSWindow *window)
{
    SEL selector = NSSelectorFromString(@"pearsWindowServerIdentifier");
    if (window == nil || ![window respondsToSelector:selector])
        return 0;
    uint32_t (*invoke)(id, SEL) = (uint32_t (*)(id, SEL))objc_msgSend;
    return invoke(window, selector);
}

static void PearsRegisterTrackingRect(NSView *view,
                                      PearsViewTrackingRect *trackingRect)
{
    uint32_t identifier = PearsViewWindowIdentifier(view.window);
    if (identifier == 0 || trackingRect.registeredWindowIdentifier == identifier)
        return;
    NSRect rect = [view convertRect:trackingRect.rect toView:nil];
    double left = floor(rect.origin.x), top = floor(rect.origin.y);
    double right = ceil(NSMaxX(rect)), bottom = ceil(NSMaxY(rect));
    PearsWindowRect serverRect = {left, top, fmax(0.0, right - left),
                                  fmax(0.0, bottom - top)};
    if (pears_ws_tracking_set(identifier, (uint64_t)trackingRect.tag,
                              serverRect) == 0)
        trackingRect.registeredWindowIdentifier = identifier;
}

static void PearsRemoveServerTrackingRect(PearsViewTrackingRect *trackingRect)
{
    if (trackingRect.registeredWindowIdentifier == 0)
        return;
    (void)pears_ws_tracking_remove(trackingRect.registeredWindowIdentifier,
                                   (uint64_t)trackingRect.tag);
    trackingRect.registeredWindowIdentifier = 0;
}

static void PearsRegisterTrackingArea(NSView *view, NSTrackingArea *area)
{
    uint32_t identifier = PearsViewWindowIdentifier(view.window);
    if (identifier == 0 || ![area isEnabled])
        return;
    NSNumber *registeredWindow =
        objc_getAssociatedObject(area, &PearsTrackingAreaWindowKey);
    if (registeredWindow.unsignedIntValue == identifier)
        return;
    NSNumber *tag = objc_getAssociatedObject(area, &PearsTrackingAreaTagKey);
    if (tag == nil) {
        @synchronized ([NSView class]) {
            PearsNextTrackingRectTag++;
            if (PearsNextTrackingRectTag <= 0)
                PearsNextTrackingRectTag = 1;
            tag = @(PearsNextTrackingRectTag);
        }
        objc_setAssociatedObject(area, &PearsTrackingAreaTagKey, tag,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSRect rect = (area.options & NSTrackingInVisibleRect) != 0 ?
        view.visibleRect : area.rect;
    rect = [view convertRect:rect toView:nil];
    double left = floor(rect.origin.x), top = floor(rect.origin.y);
    double right = ceil(NSMaxX(rect)), bottom = ceil(NSMaxY(rect));
    PearsWindowRect serverRect = {left, top, fmax(0.0, right - left),
                                  fmax(0.0, bottom - top)};
    if (pears_ws_tracking_set(identifier, tag.unsignedLongLongValue,
                              serverRect) == 0)
        objc_setAssociatedObject(area, &PearsTrackingAreaWindowKey, @(identifier),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void PearsRemoveServerTrackingArea(NSTrackingArea *area)
{
    NSNumber *identifier =
        objc_getAssociatedObject(area, &PearsTrackingAreaWindowKey);
    NSNumber *tag = objc_getAssociatedObject(area, &PearsTrackingAreaTagKey);
    if (identifier != nil && tag != nil)
        (void)pears_ws_tracking_remove(identifier.unsignedIntValue,
                                       tag.unsignedLongLongValue);
    objc_setAssociatedObject(area, &PearsTrackingAreaWindowKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL PearsPointInsideRoundedBounds(NSPoint point, NSRect bounds,
                                          NSViewCornerRadii *radii)
{
    double values[4] = {radii.topLeft, radii.topRight,
                        radii.bottomLeft, radii.bottomRight};
    NSPoint centers[4] = {
        NSMakePoint(NSMinX(bounds) + values[0], NSMaxY(bounds) - values[0]),
        NSMakePoint(NSMaxX(bounds) - values[1], NSMaxY(bounds) - values[1]),
        NSMakePoint(NSMinX(bounds) + values[2], NSMinY(bounds) + values[2]),
        NSMakePoint(NSMaxX(bounds) - values[3], NSMinY(bounds) + values[3])
    };
    BOOL corners[4] = {
        point.x < centers[0].x && point.y > centers[0].y,
        point.x > centers[1].x && point.y > centers[1].y,
        point.x < centers[2].x && point.y < centers[2].y,
        point.x > centers[3].x && point.y < centers[3].y
    };
    for (NSUInteger index = 0; index < 4; index++) {
        double radius = values[index];
        if (!corners[index] || radius <= 0.0)
            continue;
        double dx = (point.x - centers[index].x) / radius;
        double dy = (point.y - centers[index].y) / radius;
        if (dx * dx + dy * dy > 1.0)
            return NO;
    }
    return YES;
}

static void PearsDispatchTrackingTransition(NSView *view,
                                            PearsViewTrackingRect *trackingRect,
                                            BOOL inside, NSPoint location,
                                            NSEventModifierFlags modifiers,
                                            NSTimeInterval timestamp,
                                            NSWindow *window)
{
    id owner = trackingRect.owner;
    if (owner == nil) {
        [view removeTrackingRect:trackingRect.tag];
        return;
    }
    if (trackingRect.inside == inside)
        return;
    trackingRect.inside = inside;
    NSEventType type = inside ? NSEventTypeMouseEntered : NSEventTypeMouseExited;
    SEL callback = inside ? @selector(mouseEntered:) : @selector(mouseExited:);
    if (![owner respondsToSelector:callback])
        return;
    NSEvent *trackingEvent = [NSEvent enterExitEventWithType:type location:location
        modifierFlags:modifiers timestamp:timestamp windowNumber:0 context:nil
        eventNumber:trackingRect.tag trackingNumber:trackingRect.tag
        userData:trackingRect.userData];
    [trackingEvent pearsSetWindow:window];
    if (inside)
        [owner mouseEntered:trackingEvent];
    else
        [owner mouseExited:trackingEvent];
}

static void distribute_axis(double oldOrigin, double oldLength,
                            double newLength,
                            double childOrigin, double childLength,
                            BOOL flexibleLeading, BOOL flexibleSize,
                            BOOL flexibleTrailing,
                            double *resultOrigin, double *resultLength)
{
    double leading = childOrigin - oldOrigin;
    double trailing = oldOrigin + oldLength - childOrigin - childLength;
    double delta = newLength - oldLength;
    double leadingDelta = 0.0;
    double sizeDelta = 0.0;
    double total = (flexibleLeading ? leading : 0.0) +
                   (flexibleSize ? childLength : 0.0) +
                   (flexibleTrailing ? trailing : 0.0);
    unsigned flexibleCount = (unsigned)flexibleLeading + (unsigned)flexibleSize +
                             (unsigned)flexibleTrailing;

    if (!isfinite(leading) || !isfinite(trailing) || !isfinite(delta) ||
        !isfinite(total) || !isfinite(childLength)) {
        *resultOrigin = childOrigin;
        *resultLength = childLength;
        return;
    }
    if (flexibleCount != 0) {
        if (isfinite(total) && fabs(total) > 1e-12) {
            if (flexibleLeading)
                leadingDelta = delta * leading / total;
            if (flexibleSize)
                sizeDelta = delta * childLength / total;
        } else {
            double each = delta / flexibleCount;
            leadingDelta = flexibleLeading ? each : 0.0;
            sizeDelta = flexibleSize ? each : 0.0;
        }
    }

    double adjustedLength = childLength + sizeDelta;
    double adjustedOrigin = childOrigin + leadingDelta;
    if (!isfinite(adjustedOrigin) || !isfinite(adjustedLength)) {
        *resultOrigin = childOrigin;
        *resultLength = childLength;
        return;
    }
    if (adjustedLength < 0.0)
        adjustedLength = 0.0;
    *resultOrigin = adjustedOrigin;
    *resultLength = adjustedLength;
}

@interface NSView (PearsAutoresizingPrivate)
- (void)pearsResizeSubviewsFromBounds:(NSRect)oldBounds toBounds:(NSRect)newBounds;
@end

@interface NSView (PearsConversionPrivate)
- (NSView *)pearsRootView;
- (BOOL)pearsConvertPointToWindow:(NSPoint)point result:(NSPoint *)result;
- (BOOL)pearsConvertPointFromWindow:(NSPoint)point result:(NSPoint *)result;
@end

@interface NSView (PearsHierarchyCallbacksPrivate)
- (void)viewWillMoveToSuperview:(NSView *)superview;
- (void)viewDidMoveToSuperview;
- (void)viewWillMoveToWindow:(NSWindow *)window;
- (void)viewDidMoveToWindow;
- (void)willRemoveSubview:(NSView *)subview;
- (void)didAddSubview:(NSView *)subview;
@end

@interface NSView (PearsHierarchyMutationPrivate)
- (void)pearsDetachFromSuperviewNotifyingWindow:(BOOL)notifyWindow;
- (void)pearsNotifyWindowTransition:(NSWindow *)window willMove:(BOOL)willMove;
@end

@implementation NSView

- (void)pearsResizeSubviewsFromBounds:(NSRect)oldBounds toBounds:(NSRect)newBounds
{
    if (!_vFlags.autoresizeSubviews)
        return;
    NSArray<NSView *> *children = self.subviews;
    for (NSView *child in children) {
        NSUInteger mask = child.autoresizingMask;
        NSRect oldFrame = child->_frame;
        NSRect newFrame = oldFrame;
        distribute_axis(oldBounds.origin.x, oldBounds.size.width,
                        newBounds.size.width,
                        oldFrame.origin.x, oldFrame.size.width,
                        (mask & NSViewMinXMargin) != 0,
                        (mask & NSViewWidthSizable) != 0,
                        (mask & NSViewMaxXMargin) != 0,
                        &newFrame.origin.x, &newFrame.size.width);
        distribute_axis(oldBounds.origin.y, oldBounds.size.height,
                        newBounds.size.height,
                        oldFrame.origin.y, oldFrame.size.height,
                        (mask & NSViewMinYMargin) != 0,
                        (mask & NSViewHeightSizable) != 0,
                        (mask & NSViewMaxYMargin) != 0,
                        &newFrame.origin.y, &newFrame.size.height);
        if (!isfinite(newFrame.origin.x) || !isfinite(newFrame.origin.y) ||
            !isfinite(newFrame.size.width) || !isfinite(newFrame.size.height))
            continue;
        if (oldFrame.origin.x == newFrame.origin.x &&
            oldFrame.origin.y == newFrame.origin.y &&
            oldFrame.size.width == newFrame.size.width &&
            oldFrame.size.height == newFrame.size.height)
            continue;
        NSRect oldChildBounds = child->_bounds;
        child->_frame = newFrame;
        if (child->_bounds.size.width == oldFrame.size.width)
            child->_bounds.size.width = newFrame.size.width;
        if (child->_bounds.size.height == oldFrame.size.height)
            child->_bounds.size.height = newFrame.size.height;
        if (oldChildBounds.size.width != child->_bounds.size.width ||
            oldChildBounds.size.height != child->_bounds.size.height)
            [child pearsResizeSubviewsFromBounds:oldChildBounds toBounds:child->_bounds];
    }
}

- (instancetype)init
{
    return [self initWithFrame:NSMakeRect(0, 0, 0, 0)];
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super init];
    if (self != nil) {
        _frame = frame;
        _bounds = NSMakeRect(0, 0, frame.size.width, frame.size.height);
        _alphaValue = 1.0;
        // AppKit containers resize their children by default.
        _vFlags.autoresizeSubviews = 1;
    }
    return self;
}

- (NSRect)frame { return _frame; }
- (NSRect)bounds { return _bounds; }
- (double)alphaValue { return _alphaValue; }
- (void)setAlphaValue:(double)value
{
    if (!isfinite(value))
        return;
    value = fmin(1.0, fmax(0.0, value));
    if (_alphaValue == value)
        return;
    _alphaValue = value;
    [self setNeedsDisplay:YES];
}
- (void)setBounds:(NSRect)bounds
{
    if (!isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) ||
        !isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
        bounds.size.width < 0.0 || bounds.size.height < 0.0)
        return;
    if (_bounds.origin.x == bounds.origin.x && _bounds.origin.y == bounds.origin.y &&
        _bounds.size.width == bounds.size.width && _bounds.size.height == bounds.size.height)
        return;
    NSRect oldBounds = _bounds;
    _bounds = bounds;
    if (oldBounds.size.width != bounds.size.width ||
        oldBounds.size.height != bounds.size.height)
        [self resizeSubviewsWithOldSize:oldBounds.size];
    [self setNeedsDisplay:YES];
    if (objc_getAssociatedObject(self, &PearsViewPostsBoundsChangesKey) != nil)
        [[NSNotificationCenter defaultCenter]
            postNotificationName:NSViewBoundsDidChangeNotification
                          object:self];
}
- (void)setBoundsOrigin:(NSPoint)origin
{
    if (!isfinite(origin.x) || !isfinite(origin.y))
        return;
    NSRect bounds = _bounds;
    bounds.origin = origin;
    [self setBounds:bounds];
}
- (void)setBoundsSize:(NSSize)size
{
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width < 0.0 || size.height < 0.0)
        return;
    NSRect bounds = _bounds;
    bounds.size = size;
    [self setBounds:bounds];
}
- (void)setFrame:(NSRect)frame
{
    if (!isfinite(frame.origin.x) || !isfinite(frame.origin.y) ||
        !isfinite(frame.size.width) || !isfinite(frame.size.height) ||
        frame.size.width < 0.0 || frame.size.height < 0.0)
        return;
    NSRect oldFrame = _frame;
    NSRect oldBounds = _bounds;
    if (oldFrame.origin.x == frame.origin.x && oldFrame.origin.y == frame.origin.y &&
        oldFrame.size.width == frame.size.width && oldFrame.size.height == frame.size.height)
        return;
    _frame = frame;
    objc_setAssociatedObject(self, &PearsViewEffectiveCornerRadiiKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_bounds.size.width == oldFrame.size.width)
        _bounds.size.width = frame.size.width;
    if (_bounds.size.height == oldFrame.size.height)
        _bounds.size.height = frame.size.height;
    if (oldBounds.size.width != _bounds.size.width ||
        oldBounds.size.height != _bounds.size.height)
        [self resizeSubviewsWithOldSize:oldBounds.size];
    // The window renderer repaints the full content tree, clearing the old
    // frame before drawing the view at its new geometry.
    [self setNeedsDisplay:YES];
    // Dependent child corner configurations resolve against this container's
    // geometry, so a frame change invalidates only opted-in branches.
    [self _viewDidChangeEffectiveCornerRadii];
    [self pearsUpdateLayerGeometry];
    [self pearsRefreshTrackingRects];
    if (objc_getAssociatedObject(self, &PearsViewPostsFrameChangesKey) != nil)
        [[NSNotificationCenter defaultCenter]
            postNotificationName:NSViewFrameDidChangeNotification
                          object:self];
    if (!NSEqualRects(oldBounds, _bounds) &&
        objc_getAssociatedObject(self, &PearsViewPostsBoundsChangesKey) != nil)
        [[NSNotificationCenter defaultCenter]
            postNotificationName:NSViewBoundsDidChangeNotification
                          object:self];
}

- (BOOL)postsFrameChangedNotifications
{
    return objc_getAssociatedObject(self, &PearsViewPostsFrameChangesKey) != nil;
}

- (void)setPostsFrameChangedNotifications:(BOOL)posts
{
    objc_setAssociatedObject(self, &PearsViewPostsFrameChangesKey,
        posts ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)postsBoundsChangedNotifications
{
    return objc_getAssociatedObject(self, &PearsViewPostsBoundsChangesKey) != nil;
}

- (void)setPostsBoundsChangedNotifications:(BOOL)posts
{
    objc_setAssociatedObject(self, &PearsViewPostsBoundsChangesKey,
        posts ? @YES : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)setFrameOrigin:(NSPoint)origin
{
    NSRect frame = _frame;
    frame.origin = origin;
    [self setFrame:frame];
}
- (void)setFrameSize:(NSSize)size
{
    NSRect frame = _frame;
    frame.size = size;
    [self setFrame:frame];
}
- (BOOL)isFlipped { return NO; }
- (NSWindow *)window
{
    NSView *root = [self pearsRootView];
    NSResponder *owner = root.nextResponder;
    return [owner isKindOfClass:[NSWindow class]] ? (NSWindow *)owner : nil;
}
- (NSView *)pearsRootView
{
    NSView *root = self;
    NSView *visited[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    unsigned int count = 0;
    for (unsigned int depth = 0; depth < PEARS_VIEW_COORDINATE_MAX_DEPTH; ++depth) {
        for (unsigned int index = 0; index < count; ++index) {
            if (visited[index] == root) {
                PearsViewDiagnostic("cyclic superview hierarchy");
                return nil;
            }
        }
        visited[count++] = root;
        NSView *parent = root.superview;
        if (!parent)
            return root;
        root = parent;
    }
    PearsViewDiagnostic("superview hierarchy exceeds traversal depth");
    return nil;
}

- (NSTrackingRectTag)addTrackingRect:(NSRect)rect owner:(id)owner
                            userData:(void *)userData assumeInside:(BOOL)assumeInside
{
    if (owner == nil || !isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0)
        return 0;

    PearsViewTrackingRect *trackingRect = [[PearsViewTrackingRect alloc] init];
    @synchronized ([NSView class]) {
        PearsNextTrackingRectTag++;
        if (PearsNextTrackingRectTag <= 0)
            PearsNextTrackingRectTag = 1;
        trackingRect.tag = PearsNextTrackingRectTag;
    }
    trackingRect.rect = rect;
    trackingRect.owner = owner;
    trackingRect.userData = userData;
    trackingRect.inside = assumeInside;
    NSMutableArray *rects = PearsViewTrackingRects(self, YES);
    @synchronized (self) { [rects addObject:trackingRect]; }
    PearsRegisterTrackingRect(self, trackingRect);
    return trackingRect.tag;
}

- (void)removeTrackingRect:(NSTrackingRectTag)tag
{
    if (tag <= 0)
        return;
    NSMutableArray *rects = PearsViewTrackingRects(self, NO);
    if (rects == nil)
        return;
    @synchronized (self) {
        for (NSInteger index = (NSInteger)rects.count - 1; index >= 0; index--) {
            PearsViewTrackingRect *trackingRect = rects[(NSUInteger)index];
            if (trackingRect.tag == tag) {
                PearsRemoveServerTrackingRect(trackingRect);
                [rects removeObjectAtIndex:(NSUInteger)index];
            }
        }
    }
}

- (NSArray<NSTrackingArea *> *)trackingAreas
{
    NSMutableArray *areas = PearsViewTrackingAreas(self, NO);
    if (areas == nil)
        return @[];
    @synchronized (self) { return [areas copy]; }
}

- (void)addTrackingArea:(NSTrackingArea *)trackingArea
{
    if (trackingArea == nil || ![trackingArea isKindOfClass:[NSTrackingArea class]])
        return;
    NSMutableArray *areas = PearsViewTrackingAreas(self, YES);
    @synchronized (self) {
        if ([areas indexOfObjectIdenticalTo:trackingArea] != NSNotFound)
            return;
        [areas addObject:trackingArea];
    }
    [trackingArea setEnabled:YES];
    PearsRegisterTrackingArea(self, trackingArea);
    [self pearsRefreshTrackingRects];
}

- (void)removeTrackingArea:(NSTrackingArea *)trackingArea
{
    if (trackingArea == nil)
        return;
    NSMutableArray *areas = PearsViewTrackingAreas(self, NO);
    if (areas == nil)
        return;
    @synchronized (self) {
        NSUInteger index = [areas indexOfObjectIdenticalTo:trackingArea];
        if (index == NSNotFound)
            return;
        [areas removeObjectAtIndex:index];
    }
    PearsRemoveServerTrackingArea(trackingArea);
    [trackingArea setEnabled:NO];
    [self pearsRefreshTrackingRects];
}

- (NSArray<NSGestureRecognizer *> *)gestureRecognizers
{
    NSMutableArray *gestures = objc_getAssociatedObject(self, &PearsViewGestureRecognizersKey);
    if (gestures == nil)
        return @[];
    @synchronized (self) { return [gestures copy]; }
}

- (void)addGestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
{
    if (gestureRecognizer == nil || ![gestureRecognizer isKindOfClass:[NSGestureRecognizer class]])
        return;
    NSMutableArray *gestures = objc_getAssociatedObject(self, &PearsViewGestureRecognizersKey);
    @synchronized (self) {
        if (gestures == nil) {
            gestures = [[NSMutableArray alloc] init];
            objc_setAssociatedObject(self, &PearsViewGestureRecognizersKey, gestures,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if ([gestures indexOfObjectIdenticalTo:gestureRecognizer] != NSNotFound)
            return;
        [gestures addObject:gestureRecognizer];
    }
    [gestureRecognizer setView:self];
}

- (void)removeGestureRecognizer:(NSGestureRecognizer *)gestureRecognizer
{
    NSMutableArray *gestures = objc_getAssociatedObject(self, &PearsViewGestureRecognizersKey);
    if (gestures == nil || gestureRecognizer == nil)
        return;
    @synchronized (self) {
        NSUInteger index = [gestures indexOfObjectIdenticalTo:gestureRecognizer];
        if (index == NSNotFound)
            return;
        [gestures removeObjectAtIndex:index];
    }
    [gestureRecognizer setView:nil];
}

- (void)updateTrackingAreas
{
    // Subclasses update their tracking area registrations here.
}

- (void)resetCursorRects
{
    objc_setAssociatedObject(self, &PearsViewCursorRectsKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)cursorUpdate:(NSEvent *)event
{
    if (event == nil)
        return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    for (NSView *child in [self.subviews reverseObjectEnumerator]) {
        if ([child hitTest:point] != nil) {
            [child cursorUpdate:event];
            return;
        }
    }
    NSArray<PearsViewCursorRect *> *rects =
        objc_getAssociatedObject(self, &PearsViewCursorRectsKey);
    for (PearsViewCursorRect *entry in [rects reverseObjectEnumerator]) {
        if (PearsRectContainsPoint(entry.rect, point)) {
            [entry.cursor set];
            return;
        }
    }
}

- (void)addCursorRect:(NSRect)rect cursor:(NSCursor *)cursor
{
    if (cursor == nil || !isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0)
        return;
    NSMutableArray<PearsViewCursorRect *> *rects =
        objc_getAssociatedObject(self, &PearsViewCursorRectsKey);
    if (rects == nil) {
        rects = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(self, &PearsViewCursorRectsKey, rects,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    PearsViewCursorRect *entry = [[PearsViewCursorRect alloc] init];
    entry.rect = rect;
    entry.cursor = cursor;
    [rects addObject:entry];
}

- (void)removeCursorRect:(NSRect)rect cursor:(NSCursor *)cursor
{
    NSMutableArray<PearsViewCursorRect *> *rects =
        objc_getAssociatedObject(self, &PearsViewCursorRectsKey);
    if (rects == nil)
        return;
    for (NSInteger index = (NSInteger)rects.count - 1; index >= 0; --index) {
        PearsViewCursorRect *entry = rects[(NSUInteger)index];
        if (entry.cursor == cursor && NSEqualRects(entry.rect, rect))
            [rects removeObjectAtIndex:(NSUInteger)index];
    }
}

- (void)mouseMoved:(NSEvent *)event
{
    PearsViewDispatchGestureEvent(self, event, @selector(mouseMoved:));
}

- (void)mouseDown:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(mouseDown:)); }
- (void)mouseDragged:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(mouseDragged:)); }
- (void)mouseUp:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(mouseUp:)); }
- (void)rightMouseDown:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(rightMouseDown:)); }
- (void)rightMouseDragged:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(rightMouseDragged:)); }
- (void)rightMouseUp:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(rightMouseUp:)); }
- (void)otherMouseDown:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(otherMouseDown:)); }
- (void)otherMouseDragged:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(otherMouseDragged:)); }
- (void)otherMouseUp:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(otherMouseUp:)); }
- (void)scrollWheel:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(scrollWheel:)); }
- (void)magnifyWithEvent:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(magnifyWithEvent:)); }
- (void)rotateWithEvent:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(rotateWithEvent:)); }
- (void)swipeWithEvent:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(swipeWithEvent:)); }
- (void)pressureChangeWithEvent:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(pressureChangeWithEvent:)); }
- (void)touchesBeganWithEvent:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(touchesBeganWithEvent:)); }
- (void)touchesMovedWithEvent:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(touchesMovedWithEvent:)); }
- (void)touchesEndedWithEvent:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(touchesEndedWithEvent:)); }
- (void)touchesCancelledWithEvent:(NSEvent *)event { PearsViewDispatchGestureEvent(self, event, @selector(touchesCancelledWithEvent:)); }

- (void)pearsDispatchTrackingAreasForEvent:(NSEvent *)event
{
    NSArray<NSTrackingArea *> *areas = self.trackingAreas;
    if (areas.count == 0 || event == nil)
        return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    for (NSTrackingArea *area in areas) {
        if (![area isEnabled])
            continue;
        NSUInteger options = area.options;
        if ((options & NSTrackingActiveAlways) == 0 &&
            self.isHiddenOrHasHiddenAncestor)
            continue;
        NSRect rect = (options & NSTrackingInVisibleRect) != 0 ?
            self.visibleRect : area.rect;
        BOOL inside = PearsRectContainsPoint(rect, point);
        id owner = area.owner ?: self;
        SEL callback = NULL;
        BOOL transition = NO;
        if (event.type == NSEventTypeMouseEntered ||
            event.type == NSEventTypeMouseExited) {
            transition = (options & NSTrackingMouseEnteredAndExited) != 0;
            if ((event.type == NSEventTypeMouseEntered) != inside)
                continue;
            callback = event.type == NSEventTypeMouseEntered ?
                @selector(mouseEntered:) : @selector(mouseExited:);
        } else if (event.type == NSEventTypeMouseMoved &&
                   inside && (options & NSTrackingMouseMoved) != 0) {
            callback = @selector(mouseMoved:);
        } else if (event.type == NSEventTypeCursorUpdate &&
                   inside && (options & NSTrackingCursorUpdate) != 0) {
            callback = @selector(cursorUpdate:);
        } else {
            continue;
        }
        if (transition) {
            if (event.type == NSEventTypeMouseEntered && [area pearsIsInside])
                continue;
            if (event.type == NSEventTypeMouseExited && ![area pearsIsInside])
                continue;
            [area pearsSetInside:event.type == NSEventTypeMouseEntered];
        }
        if ([owner respondsToSelector:callback]) {
            void (*invoke)(id, SEL, id) = (void (*)(id, SEL, id))objc_msgSend;
            invoke(owner, callback, event);
        }
    }
}

- (void)pearsDispatchTrackingEvent:(NSEvent *)event
{
    if (event == nil || (event.type != NSEventTypeMouseEntered &&
                         event.type != NSEventTypeMouseExited))
        return;
    for (NSView *child in [self.subviews copy])
        [child pearsDispatchTrackingEvent:event];
    [self pearsDispatchTrackingAreasForEvent:event];
    NSMutableArray *rects = PearsViewTrackingRects(self, NO);
    if (rects == nil)
        return;
    NSArray<PearsViewTrackingRect *> *snapshot;
    @synchronized (self) { snapshot = [rects copy]; }
    for (PearsViewTrackingRect *trackingRect in snapshot) {
        if (trackingRect.tag != event.trackingNumber)
            continue;
        @synchronized (self) {
            if (![rects containsObject:trackingRect])
                return;
        }
        PearsDispatchTrackingTransition(self, trackingRect,
            event.type == NSEventTypeMouseEntered, event.locationInWindow,
            event.modifierFlags, event.timestamp, event.window ?: self.window);
        return;
    }
}

- (void)pearsExitTrackingRects
{
    for (NSView *child in [self.subviews copy])
        [child pearsExitTrackingRects];
    NSMutableArray *rects = PearsViewTrackingRects(self, NO);
    if (rects == nil)
        return;
    NSArray<PearsViewTrackingRect *> *snapshot;
    @synchronized (self) { snapshot = [rects copy]; }
    for (PearsViewTrackingRect *trackingRect in snapshot) {
        @synchronized (self) {
            if (![rects containsObject:trackingRect])
                continue;
        }
        PearsDispatchTrackingTransition(self, trackingRect, NO, NSZeroPoint, 0, 0,
                                        self.window);
    }
}

- (BOOL)mouse:(NSPoint)point inRect:(NSRect)rect
{
    return PearsRectContainsPoint(rect, [self convertPoint:point fromView:nil]);
}

- (BOOL)isMouseInside
{
    NSMutableArray *rects = PearsViewTrackingRects(self, NO);
    if (rects == nil)
        return NO;
    @synchronized (self) {
        for (PearsViewTrackingRect *trackingRect in rects)
            if (trackingRect.inside)
                return YES;
    }
    return NO;
}

- (void)pearsRefreshTrackingRects
{
    NSMutableArray *rects = PearsViewTrackingRects(self, NO);
    if (rects != nil) {
        NSArray<PearsViewTrackingRect *> *snapshot;
        @synchronized (self) { snapshot = [rects copy]; }
        for (PearsViewTrackingRect *trackingRect in snapshot) {
            PearsRemoveServerTrackingRect(trackingRect);
            PearsRegisterTrackingRect(self, trackingRect);
        }
    }
    for (NSTrackingArea *area in self.trackingAreas) {
        PearsRemoveServerTrackingArea(area);
        PearsRegisterTrackingArea(self, area);
    }
}

- (void)pearsUpdateTrackingRectsForEvent:(NSEvent *)event
{
    if (event == nil)
        return;
    [self pearsDispatchTrackingAreasForEvent:event];
    NSArray *children = [self.subviews copy];
    for (NSView *child in children)
        [child pearsUpdateTrackingRectsForEvent:event];

    NSEventType eventType = event.type;
    BOOL pointerEvent = eventType == NSEventTypeMouseMoved ||
        eventType == NSEventTypeLeftMouseDown || eventType == NSEventTypeLeftMouseUp ||
        eventType == NSEventTypeLeftMouseDragged || eventType == NSEventTypeRightMouseDown ||
        eventType == NSEventTypeRightMouseUp || eventType == NSEventTypeRightMouseDragged ||
        eventType == NSEventTypeOtherMouseDown || eventType == NSEventTypeOtherMouseUp ||
        eventType == NSEventTypeOtherMouseDragged;
    if (!pointerEvent)
        return;

    NSMutableArray *rects = PearsViewTrackingRects(self, NO);
    if (rects == nil)
        return;
    NSArray<PearsViewTrackingRect *> *snapshot;
    @synchronized (self) { snapshot = [rects copy]; }
    if (snapshot.count == 0)
        return;
    NSPoint localPoint = [self convertPoint:event.locationInWindow fromView:nil];
    for (PearsViewTrackingRect *trackingRect in snapshot) {
        @synchronized (self) {
            if (![rects containsObject:trackingRect])
                continue;
        }
        BOOL nowInside = !self.isHiddenOrHasHiddenAncestor &&
            PearsRectContainsPoint(trackingRect.rect, localPoint);
        PearsDispatchTrackingTransition(self, trackingRect, nowInside,
            event.locationInWindow, event.modifierFlags, event.timestamp, event.window);
    }
}

- (BOOL)pearsConvertPointToWindow:(NSPoint)point result:(NSPoint *)result
{
    if (!result)
        return NO;
    PearsViewRect frames[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    PearsViewRect bounds[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    int parentFlipped[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    int viewFlipped[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    NSView *__unsafe_unretained path[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    NSView *view = self;
    unsigned int count = 0;
    while (view) {
        if (count == PEARS_VIEW_COORDINATE_MAX_DEPTH) {
            PearsViewDiagnostic("point conversion exceeds traversal depth");
            return NO;
        }
        for (unsigned int index = 0; index < count; ++index) {
            if (path[index] == view) {
                PearsViewDiagnostic("cyclic hierarchy during point conversion");
                return NO;
            }
        }
        path[count] = view;
        NSView *parent = view.superview;
        NSRect frame = view.frame, viewBounds = view.bounds;
        frames[count] = (PearsViewRect){frame.origin.x, frame.origin.y,
                                        frame.size.width, frame.size.height};
        bounds[count] = (PearsViewRect){viewBounds.origin.x, viewBounds.origin.y,
                                        viewBounds.size.width, viewBounds.size.height};
        parentFlipped[count] = parent ? parent.isFlipped : NO;
        viewFlipped[count] = view.isFlipped;
        ++count;
        view = parent;
    }
    PearsViewPoint converted;
    if (pears_view_point_through_hierarchy((PearsViewPoint){point.x, point.y},
            frames, bounds, parentFlipped, viewFlipped, count, 1, &converted) != 0)
        return NO;
    *result = NSMakePoint(converted.x, converted.y);
    return YES;
}

- (BOOL)pearsConvertPointFromWindow:(NSPoint)point result:(NSPoint *)result
{
    if (!result)
        return NO;
    PearsViewRect frames[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    PearsViewRect bounds[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    int parentFlipped[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    int viewFlipped[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    NSView *__unsafe_unretained path[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    NSView *view = self;
    unsigned int count = 0;
    while (view) {
        if (count == PEARS_VIEW_COORDINATE_MAX_DEPTH) {
            PearsViewDiagnostic("point conversion exceeds traversal depth");
            return NO;
        }
        for (unsigned int index = 0; index < count; ++index) {
            if (path[index] == view) {
                PearsViewDiagnostic("cyclic hierarchy during point conversion");
                return NO;
            }
        }
        path[count] = view;
        NSView *parent = view.superview;
        NSRect frame = view.frame, viewBounds = view.bounds;
        frames[count] = (PearsViewRect){frame.origin.x, frame.origin.y,
                                        frame.size.width, frame.size.height};
        bounds[count] = (PearsViewRect){viewBounds.origin.x, viewBounds.origin.y,
                                        viewBounds.size.width, viewBounds.size.height};
        parentFlipped[count] = parent ? parent.isFlipped : NO;
        viewFlipped[count] = view.isFlipped;
        ++count;
        view = parent;
    }
    PearsViewPoint local;
    if (pears_view_point_through_hierarchy((PearsViewPoint){point.x, point.y},
            frames, bounds, parentFlipped, viewFlipped, count, 0, &local) != 0)
        return NO;
    *result = NSMakePoint(local.x, local.y);
    return YES;
}

- (NSPoint)convertPoint:(NSPoint)point toView:(NSView *)view
{
    NSPoint inWindow;
    NSView *sourceRoot = [self pearsRootView];
    NSView *targetRoot = view ? [view pearsRootView] : sourceRoot;
    if (sourceRoot != targetRoot ||
        ![self pearsConvertPointToWindow:point result:&inWindow])
        return point;
    if (!view)
        return inWindow;
    NSPoint converted;
    return [view pearsConvertPointFromWindow:inWindow result:&converted] ? converted : point;
}

- (NSPoint)convertPoint:(NSPoint)point fromView:(NSView *)view
{
    if (!view) {
        NSPoint converted;
        return [self pearsConvertPointFromWindow:point result:&converted] ? converted : point;
    }
    NSView *sourceRoot = [view pearsRootView];
    if (sourceRoot != [self pearsRootView])
        return point;
    NSPoint inWindow;
    if (![view pearsConvertPointToWindow:point result:&inWindow])
        return point;
    NSPoint converted;
    return [self pearsConvertPointFromWindow:inWindow result:&converted] ? converted : point;
}

static NSRect rect_from_points(NSPoint a, NSPoint b, NSPoint c, NSPoint d)
{
    PearsViewRect result = pears_view_rect_from_corners(
        (PearsViewPoint){a.x, a.y}, (PearsViewPoint){b.x, b.y},
        (PearsViewPoint){c.x, c.y}, (PearsViewPoint){d.x, d.y});
    return NSMakeRect(result.x, result.y, result.width, result.height);
}

- (NSRect)convertRect:(NSRect)rect toView:(NSView *)view
{
    NSPoint a = [self convertPoint:rect.origin toView:view];
    NSPoint b = [self convertPoint:NSMakePoint(NSMaxX(rect), rect.origin.y) toView:view];
    NSPoint c = [self convertPoint:NSMakePoint(rect.origin.x, NSMaxY(rect)) toView:view];
    NSPoint d = [self convertPoint:NSMakePoint(NSMaxX(rect), NSMaxY(rect)) toView:view];
    return rect_from_points(a, b, c, d);
}

- (NSRect)convertRect:(NSRect)rect fromView:(NSView *)view
{
    NSPoint a = [self convertPoint:rect.origin fromView:view];
    NSPoint b = [self convertPoint:NSMakePoint(NSMaxX(rect), rect.origin.y) fromView:view];
    NSPoint c = [self convertPoint:NSMakePoint(rect.origin.x, NSMaxY(rect)) fromView:view];
    NSPoint d = [self convertPoint:NSMakePoint(NSMaxX(rect), NSMaxY(rect)) fromView:view];
    return rect_from_points(a, b, c, d);
}

- (NSSize)convertSize:(NSSize)size toView:(NSView *)view
{
    if (!isfinite(size.width) || !isfinite(size.height))
        return size;
    NSPoint origin = [self convertPoint:NSZeroPoint toView:view];
    NSPoint delta = [self convertPoint:NSMakePoint(size.width, size.height) toView:view];
    return NSMakeSize(delta.x - origin.x, delta.y - origin.y);
}

- (NSSize)convertSize:(NSSize)size fromView:(NSView *)view
{
    if (!isfinite(size.width) || !isfinite(size.height))
        return size;
    NSPoint origin = [self convertPoint:NSZeroPoint fromView:view];
    NSPoint delta = [self convertPoint:NSMakePoint(size.width, size.height) fromView:view];
    return NSMakeSize(delta.x - origin.x, delta.y - origin.y);
}

- (NSRect)visibleRect
{
    if (self.isHiddenOrHasHiddenAncestor)
        return NSZeroRect;
    NSRect visible = _bounds;
    NSView *child = self;
    for (unsigned int depth = 0; child.superview; ++depth) {
        if (depth == PEARS_VIEW_COORDINATE_MAX_DEPTH)
            return NSZeroRect;
        NSView *parent = child.superview;
        if (parent.isHiddenOrHasHiddenAncestor)
            return NSZeroRect;
        visible = [child convertRect:visible toView:parent];
        // A view's own drawing is bounded by its bounds, but descendants may
        // extend beyond them unless the ancestor explicitly clips its subtree.
        if (parent->_clipsToBounds) {
            visible = NSIntersectionRect(visible, parent.bounds);
            if (NSIsEmptyRect(visible))
                return NSZeroRect;
        }
        child = parent;
    }
    return child == self ? visible : [self convertRect:visible fromView:child];
}

- (NSRect)centerScanRect:(NSRect)rect
{
    if (!isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width < 0.0 || rect.size.height < 0.0)
        return rect;
    double scale = 1.0;
    NSWindow *window = self.window;
    SEL scaleSelector = NSSelectorFromString(@"backingScaleFactor");
    if ([window respondsToSelector:scaleSelector]) {
        double (*getScale)(id, SEL) = (double (*)(id, SEL))objc_msgSend;
        double candidate = getScale(window, scaleSelector);
        if (isfinite(candidate) && candidate > 0.0)
            scale = candidate;
    }
    double centerX = round((rect.origin.x + rect.size.width * 0.5) * scale) / scale;
    double centerY = round((rect.origin.y + rect.size.height * 0.5) * scale) / scale;
    rect.origin.x = centerX - rect.size.width * 0.5;
    rect.origin.y = centerY - rect.size.height * 0.5;
    return rect;
}

- (NSView *)hitTest:(NSPoint)point
{
    if (self.isHiddenOrHasHiddenAncestor || _alphaValue <= 0.0)
        return nil;
    PearsViewPoint local;
    NSView *parent = _superview;
    if (pears_view_point_from_parent((PearsViewPoint){point.x, point.y},
            (PearsViewRect){_frame.origin.x, _frame.origin.y, _frame.size.width, _frame.size.height},
            (PearsViewRect){_bounds.origin.x, _bounds.origin.y, _bounds.size.width, _bounds.size.height},
            parent ? parent.isFlipped : NO, self.isFlipped, &local) != 0)
        return nil;
    NSPoint localPoint = NSMakePoint(local.x, local.y);
    BOOL insideBounds = NSPointInRect(localPoint, _bounds) &&
        PearsPointInsideRoundedBounds(localPoint, _bounds, self._effectiveCornerRadii);
    if (!insideBounds && _clipsToBounds)
        return nil;

    NSArray<NSView *> *children = self.subviews;
    for (NSUInteger index = children.count; index > 0; index--) {
        NSView *hit = [children[index - 1] hitTest:localPoint];
        if (hit)
            return hit;
    }
    return insideBounds && !self.ignoresMouseEvents ? self : nil;
}

- (BOOL)isDescendantOf:(NSView *)view
{
    if (view == nil)
        return NO;
    NSView *visited[PEARS_VIEW_COORDINATE_MAX_DEPTH];
    unsigned int count = 0;
    for (NSView *ancestor = self; ancestor != nil; ancestor = ancestor.superview) {
        if (count == PEARS_VIEW_COORDINATE_MAX_DEPTH)
            return NO;
        for (unsigned int index = 0; index < count; ++index)
            if (visited[index] == ancestor)
                return NO;
        visited[count++] = ancestor;
        if (ancestor == view)
            return YES;
    }
    return NO;
}
- (BOOL)ignoresMouseEvents
{
    return _vFlags.ignoreHitTest != 0;
}
- (BOOL)clipsToBounds
{
    return _clipsToBounds != 0;
}
- (void)setClipsToBounds:(BOOL)clipsToBounds
{
    BOOL clips = clipsToBounds != NO;
    if (_clipsToBounds == clips)
        return;
    _clipsToBounds = clips;
    [self setNeedsDisplay:YES];
}
- (void)setIgnoresMouseEvents:(BOOL)ignoresMouseEvents
{
    _vFlags.ignoreHitTest = ignoresMouseEvents != NO;
}
- (NSView *)superview { return _superview; }
- (BOOL)isHidden
{
    return [objc_getAssociatedObject(self, &PearsViewHiddenKey) boolValue];
}
- (void)setHidden:(BOOL)hidden
{
    if (self.isHidden == hidden)
        return;
    BOOL wasHidden = self.isHiddenOrHasHiddenAncestor;
    objc_setAssociatedObject(self, &PearsViewHiddenKey, @(hidden),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    BOOL isHidden = self.isHiddenOrHasHiddenAncestor;
    if (wasHidden != isHidden) {
        if (isHidden)
            [self viewDidHide];
        else
            [self viewDidUnhide];
        for (NSView *child in [self.subviews copy])
            [child pearsNotifyHiddenTransition:isHidden];
        [self setNeedsLayout:YES];
        NSWindow *window = self.window;
        if (window.autorecalculatesKeyViewLoop)
            [window recalculateKeyViewLoop];
    }
    [self setNeedsDisplay:YES];
    [self pearsUpdateLayerGeometry];
    [self pearsRefreshTrackingRects];
}
- (void)pearsNotifyHiddenTransition:(BOOL)hidden
{
    // A locally hidden child remains effectively hidden across an ancestor
    // transition, so neither it nor its descendants receive a transition.
    if (self.isHidden)
        return;
    if (hidden)
        [self viewDidHide];
    else
        [self viewDidUnhide];
    for (NSView *child in [self.subviews copy])
        [child pearsNotifyHiddenTransition:hidden];
}
- (BOOL)isHiddenOrHasHiddenAncestor
{
    for (NSView *view = self; view != nil; view = view.superview) {
        if (view.isHidden)
            return YES;
    }
    return NO;
}
- (NSUInteger)autoresizingMask
{
    return [objc_getAssociatedObject(self, &PearsViewAutoresizingMaskKey)
        unsignedIntegerValue];
}
- (BOOL)autoresizesSubviews
{
    return _vFlags.autoresizeSubviews != 0;
}
- (void)setAutoresizesSubviews:(BOOL)autoresizesSubviews
{
    _vFlags.autoresizeSubviews = autoresizesSubviews != NO;
}
- (void)setAutoresizingMask:(NSUInteger)mask
{
    objc_setAssociatedObject(self, &PearsViewAutoresizingMaskKey, @(mask),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSArray<NSView *> *)subviews
{
    return _subviews == nil ? @[] : [_subviews copy];
}

- (void)sortSubviewsUsingFunction:(NSComparisonResult (*)(id, id, void *))compare
                          context:(void *)context
{
    if (compare == NULL || _subviews.count < 2)
        return;
    NSMutableArray<NSView *> *orderedSubviews = [_subviews mutableCopy];
    [orderedSubviews sortUsingComparator:^NSComparisonResult(NSView *left, NSView *right) {
        return compare(left, right, context);
    }];
    _subviews = orderedSubviews;
    [self setNeedsDisplay:YES];
}

- (NSString *)toolTip
{
    return objc_getAssociatedObject(self, &PearsViewToolTipKey);
}

- (void)setToolTip:(NSString *)toolTip
{
    if (toolTip != nil && ![toolTip isKindOfClass:[NSString class]])
        return;
    objc_setAssociatedObject(self, &PearsViewToolTipKey, [toolTip copy],
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (NSView *)nextKeyView
{
    NSMapTable *nextViews = PearsViewKeyViewMap(NO, NO);
    NSView *nextView = nil;
    if (nextViews != nil) {
        @synchronized ([NSView class]) {
            nextView = [nextViews objectForKey:self];
        }
    }
    if (nextView != nil)
        return nextView;
    NSWindow *window = self.window;
    return window.autorecalculatesKeyViewLoop ?
        [window pearsAutomaticKeyViewFollowingView:self backwards:NO] : nil;
}

- (void)pearsInvalidateKeyViewLoop
{
    NSWindow *window = self.window;
    if (window.autorecalculatesKeyViewLoop)
        [window recalculateKeyViewLoop];
}

- (NSView *)previousKeyView
{
    NSMapTable *previousViews = PearsViewKeyViewMap(YES, NO);
    NSView *previousView = nil;
    if (previousViews != nil) {
        @synchronized ([NSView class]) {
            previousView = [previousViews objectForKey:self];
        }
    }
    if (previousView != nil)
        return previousView;
    NSWindow *window = self.window;
    return window.autorecalculatesKeyViewLoop ?
        [window pearsAutomaticKeyViewFollowingView:self backwards:YES] : nil;
}

- (void)setNextKeyView:(NSView *)view
{
    if (view == self || (view != nil &&
        ![view isKindOfClass:[NSView class]]))
        return;

    NSMapTable *nextViews = PearsViewKeyViewMap(NO, YES);
    NSMapTable *previousViews = PearsViewKeyViewMap(YES, YES);
    @synchronized ([NSView class]) {
        NSView *oldNext = [nextViews objectForKey:self];
        if (oldNext != nil && [previousViews objectForKey:oldNext] == self)
            [previousViews removeObjectForKey:oldNext];

        NSView *oldPrevious = view == nil ? nil :
            [previousViews objectForKey:view];
        if (oldPrevious != nil && [nextViews objectForKey:oldPrevious] == view)
            [nextViews removeObjectForKey:oldPrevious];

        [nextViews removeObjectForKey:self];
        if (view != nil) {
            [nextViews setObject:view forKey:self];
            [previousViews setObject:self forKey:view];
        }
    }
    [self pearsInvalidateKeyViewLoop];
    [view pearsInvalidateKeyViewLoop];
}

// Follow the configured key-view chain, skipping views that cannot currently
// receive focus. A visited set makes malformed/manual cycles terminate safely.
- (NSView *)pearsValidKeyViewFollowing:(BOOL)backwards
{
    NSWindow *window = self.window;
    if (window == nil)
        return nil;

    NSView *candidate = backwards ? self.previousKeyView : self.nextKeyView;
    NSMutableArray<NSView *> *visited = [[NSMutableArray alloc] init];
    while (candidate != nil && candidate != self &&
           [visited indexOfObjectIdenticalTo:candidate] == NSNotFound) {
        [visited addObject:candidate];
        if (candidate.window == window && !candidate.isHiddenOrHasHiddenAncestor &&
            [candidate canBecomeKeyView])
            return candidate;
        NSView *nextCandidate =
            backwards ? candidate.previousKeyView : candidate.nextKeyView;
        // Tahoe's valid-key-view lookup continues through the window's
        // automatic loop when no explicit link is available.
        if (nextCandidate == nil && window.autorecalculatesKeyViewLoop)
            nextCandidate = [window pearsAutomaticKeyViewFollowingView:candidate
                                                              backwards:backwards];
        candidate = nextCandidate;
    }
    return nil;
}

- (NSView *)nextValidKeyView
{
    return [self pearsValidKeyViewFollowing:NO];
}

- (NSView *)previousValidKeyView
{
    return [self pearsValidKeyViewFollowing:YES];
}

- (BOOL)canBecomeKeyView
{
    if (self.isHiddenOrHasHiddenAncestor ||
        NSIsEmptyRect(self.visibleRect) ||
        !PearsViewIsEnabledForKeyLoop(self) || ![self acceptsFirstResponder])
        return NO;
    if (![self isKindOfClass:[NSControl class]])
        return YES;

    // Text-entry controls remain reachable in the standard loop; buttons and
    // other controls require full keyboard access.
    BOOL textEntryControl = NO;
    SEL editableSelector = @selector(isEditable);
    SEL selectableSelector = @selector(isSelectable);
    if ([self respondsToSelector:editableSelector]) {
        BOOL (*invoke)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
        textEntryControl = invoke(self, editableSelector);
    }
    if (!textEntryControl && [self respondsToSelector:selectableSelector]) {
        BOOL (*invoke)(id, SEL) = (BOOL (*)(id, SEL))objc_msgSend;
        textEntryControl = invoke(self, selectableSelector);
    }
    return textEntryControl || PearsViewFullKeyboardAccessEnabled();
}

// NSView's default has no intrinsic size; subclasses such as controls override
// intrinsicContentSize and call back into this invalidation hook.
- (NSSize)intrinsicContentSize
{
    return (NSSize){-1.0, -1.0};
}

- (void)invalidateIntrinsicContentSize
{
    // The invalidation bit is associated rather than stored in an ivar so the
    // Tahoe instance layout remains unchanged.
    objc_setAssociatedObject(self, &PearsViewIntrinsicSizeInvalidKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsUpdateConstraints:YES];
    [self setNeedsLayout:YES];
    [self.superview _intrinsicContentSizeInvalidatedForChildView:self];
}

- (void)_intrinsicContentSizeInvalidatedForChildView:(NSView *)view
{
    if (view == nil || view.superview != self)
        return;
    objc_setAssociatedObject(self, &PearsViewIntrinsicSizeInvalidKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsUpdateConstraints:YES];
    [self setNeedsLayout:YES];
    [self.superview _intrinsicContentSizeInvalidatedForChildView:self];
}

- (BOOL)needsUpdateConstraints
{
    return objc_getAssociatedObject(self, &PearsViewConstraintsDirtyKey) != nil;
}

- (void)setNeedsUpdateConstraints:(BOOL)needsUpdateConstraints
{
    if (!needsUpdateConstraints) {
        objc_setAssociatedObject(self, &PearsViewConstraintsDirtyKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (self.needsUpdateConstraints)
        return;
    objc_setAssociatedObject(self, &PearsViewConstraintsDirtyKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (NSView *ancestor = self.superview; ancestor != nil;
         ancestor = ancestor.superview) {
        objc_setAssociatedObject(ancestor, &PearsViewConstraintsDirtyKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)updateConstraints
{
    // Subclasses install or revise their own constraints in this hook.
}

- (void)updateConstraintsForSubtreeIfNeeded
{
    if (!self.needsUpdateConstraints ||
        objc_getAssociatedObject(self, &PearsViewConstraintsUpdatingKey) != nil)
        return;

    objc_setAssociatedObject(self, &PearsViewConstraintsUpdatingKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
        for (NSView *child in [self.subviews copy])
            [child updateConstraintsForSubtreeIfNeeded];
        if (self.needsUpdateConstraints) {
            [self updateConstraints];
            [self setNeedsUpdateConstraints:NO];
        }
    } @finally {
        objc_setAssociatedObject(self, &PearsViewConstraintsUpdatingKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (NSSize)fittingSize
{
    NSSize size = [self intrinsicContentSize];
    if (!isfinite(size.width) || size.width < 0.0)
        size.width = 0.0;
    if (!isfinite(size.height) || size.height < 0.0)
        size.height = 0.0;
    return size;
}

// Keep hierarchy notifications overridable while making the base class safe
// for clients that do not implement optional NSView lifecycle hooks.
- (void)viewWillMoveToSuperview:(NSView *)superview { (void)superview; }
- (void)viewDidMoveToSuperview {}
- (void)viewWillMoveToWindow:(NSWindow *)window { (void)window; }
- (void)viewDidMoveToWindow
{
    // A screen transition can change pixel alignment even when view geometry
    // is unchanged. Invalidate rendering and refresh any backing layer.
    [self setNeedsDisplay:YES];
    [self pearsUpdateLayerGeometry];
    id oldObserver = objc_getAssociatedObject(self, &PearsViewBackingObserverKey);
    if (oldObserver != nil) {
        [[NSNotificationCenter defaultCenter] removeObserver:oldObserver];
        objc_setAssociatedObject(self, &PearsViewBackingObserverKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSWindow *window = self.window;
    if (window != nil) {
        id observer = [[NSNotificationCenter defaultCenter]
         addObserverForName:@"NSWindowDidChangeBackingPropertiesNotification"
                     object:window queue:nil usingBlock:^(NSNotification *note) {
            (void)note;
            [self viewDidChangeBackingProperties];
        }];
        if (observer != nil)
            objc_setAssociatedObject(self, &PearsViewBackingObserverKey, observer,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSMutableArray *rects = PearsViewTrackingRects(self, NO);
    if (rects != nil) {
        NSArray<PearsViewTrackingRect *> *snapshot;
        @synchronized (self) { snapshot = [rects copy]; }
        for (PearsViewTrackingRect *trackingRect in snapshot) {
            PearsRemoveServerTrackingRect(trackingRect);
            PearsRegisterTrackingRect(self, trackingRect);
        }
    }
    for (NSTrackingArea *area in self.trackingAreas) {
        PearsRemoveServerTrackingArea(area);
        PearsRegisterTrackingArea(self, area);
    }
}
- (void)viewDidChangeBackingProperties
{
    [self setNeedsDisplay:YES];
    [self pearsUpdateLayerGeometry];
    [self pearsRefreshTrackingRects];
    for (NSView *child in [self.subviews copy])
        [child viewDidChangeBackingProperties];
}
- (void)willRemoveSubview:(NSView *)subview { (void)subview; }
- (void)didAddSubview:(NSView *)subview { (void)subview; }

// The base view has no appearance; subclasses can render the supplied region.
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
}

// Keep invalidation pending until an explicit display pass. NSWindow's
// renderer currently redraws the full content tree, so a window-backed view
// can flush through its root while detached views draw only themselves.
- (void)setNeedsDisplay:(BOOL)needsDisplay
{
    if (needsDisplay) {
        _vFlags.needsDisplay = 1;
        objc_setAssociatedObject(self, &PearsViewDirtyRectKey,
                                 [NSValue valueWithRect:_bounds],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    _vFlags.needsDisplay = 0;
    objc_setAssociatedObject(self, &PearsViewDirtyRectKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)needsDisplay
{
    return _vFlags.needsDisplay != 0;
}

- (void)setNeedsDisplayInRect:(NSRect)rect
{
    if (!isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width < 0.0 || rect.size.height < 0.0)
        rect = _bounds;
    if (rect.size.width == 0.0 || rect.size.height == 0.0)
        return;
    NSRect clipped = NSIntersectionRect(rect, _bounds);
    if (NSIsEmptyRect(clipped))
        return;
    NSRect current = _bounds;
    NSValue *stored = objc_getAssociatedObject(self, &PearsViewDirtyRectKey);
    if (_vFlags.needsDisplay && stored != nil)
        current = [stored rectValue];
    NSRect dirty = _vFlags.needsDisplay ? NSUnionRect(current, clipped) : clipped;
    _vFlags.needsDisplay = 1;
    objc_setAssociatedObject(self, &PearsViewDirtyRectKey,
                             [NSValue valueWithRect:dirty],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // Ancestors are the scheduling boundary for a window-backed subtree.
    // Their own draw rect remains full-bounds; the leaf retains its region.
    for (NSView *ancestor = self.superview; ancestor != nil;
         ancestor = ancestor.superview)
        ancestor->_vFlags.needsDisplay = 1;
}

- (NSRect)pearsDirtyRectForDisplay
{
    NSValue *stored = objc_getAssociatedObject(self, &PearsViewDirtyRectKey);
    return self.needsDisplay && stored != nil ? [stored rectValue] : _bounds;
}

- (BOOL)needsLayout
{
    return _layoutIsClean == 0;
}

- (void)setNeedsLayout:(BOOL)needsLayout
{
    BOOL isClean = needsLayout == NO;
    if (_layoutIsClean != isClean)
        _layoutIsClean = isClean;
    if (needsLayout) {
        // A dirty descendant makes each ancestor's subtree dirty, but does not
        // make the ancestor's own layout dirty. Preserve that distinction.
        for (NSView *ancestor = self.superview; ancestor != nil;
             ancestor = ancestor.superview) {
            ancestor->_subviewLayoutIsClean = 0;
        }
    }
}

- (BOOL)wantsLayer
{
    return _atomicFlags._wantsLayer != 0;
}

- (void)setWantsLayer:(BOOL)wantsLayer
{
    BOOL requested = wantsLayer != NO;
    os_unfair_lock_lock(&_atomicFlagsLock);
    BOOL current = _atomicFlags._wantsLayer != 0;

    // Tahoe permits enabling layer backing before a backing layer exists, but
    // does not turn it off when the value is already unchanged.
    if (requested == current && (!requested || _layer != nil)) {
        os_unfair_lock_unlock(&_atomicFlagsLock);
        return;
    }

    _atomicFlags._wantsLayer = requested;
    os_unfair_lock_unlock(&_atomicFlagsLock);
    if (requested) {
        _appkitManagesLayer = 1;
        if (_layer == nil) {
            Class layerClass = NSClassFromString(@"CALayer");
            if (layerClass != Nil) {
                objc_setAssociatedObject(self, &PearsViewManagedLayerKey, @YES,
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                [self setLayer:[[layerClass alloc] init]];
            }
        }
    } else if (objc_getAssociatedObject(self, &PearsViewManagedLayerKey) != nil) {
        objc_setAssociatedObject(self, &PearsViewManagedLayerKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        _appkitManagesLayer = 0;
        [self setLayer:nil];
    }
    [self setNeedsDisplay:YES];
}

- (CALayer *)layer
{
    return _layer;
}

- (void)setLayer:(CALayer *)layer
{
    if (_layer == layer)
        return;

    CALayer *previousLayer = _layer;
    _layer = layer;
    _appkitManagesLayer =
        objc_getAssociatedObject(self, &PearsViewManagedLayerKey) != nil;
    if ([(id)layer respondsToSelector:@selector(setDelegate:)]) {
        void (*invoke)(id, SEL, id) = (void (*)(id, SEL, id))objc_msgSend;
        invoke(layer, @selector(setDelegate:), self);
    }
    if ([(id)previousLayer respondsToSelector:@selector(setDelegate:)]) {
        void (*invoke)(id, SEL, id) = (void (*)(id, SEL, id))objc_msgSend;
        invoke(previousLayer, @selector(setDelegate:), nil);
    }
    [self pearsUpdateLayerGeometry];
    [self pearsUpdateLayerCorners];
    [self setNeedsDisplay:YES];
}

- (void)pearsUpdateLayerGeometry
{
    CALayer *layer = self.layer;
    if (layer == nil)
        return;
    if ([(id)layer respondsToSelector:@selector(setBounds:)]) {
        void (*invoke)(id, SEL, NSRect) = (void (*)(id, SEL, NSRect))objc_msgSend;
        invoke(layer, @selector(setBounds:), self.bounds);
    }
    if ([(id)layer respondsToSelector:@selector(setPosition:)]) {
        void (*invoke)(id, SEL, NSPoint) = (void (*)(id, SEL, NSPoint))objc_msgSend;
        // A backing layer's bounds are view-local; its position is the center
        // of the frame in its superlayer's coordinate system.
        invoke(layer, @selector(setPosition:), NSMakePoint(
            self.frame.origin.x + self.frame.size.width * 0.5,
            self.frame.origin.y + self.frame.size.height * 0.5));
    }
}

- (void)pearsUpdateLayerCorners
{
    CALayer *layer = self.layer;
    if (layer == nil)
        return;
    NSViewCornerRadii *radii = self._effectiveCornerRadii;
    if (radii.topLeft != radii.topRight ||
        radii.topLeft != radii.bottomLeft ||
        radii.topLeft != radii.bottomRight)
        return;
    if ([(id)layer respondsToSelector:@selector(setCornerRadius:)]) {
        void (*invoke)(id, SEL, double) = (void (*)(id, SEL, double))objc_msgSend;
        invoke(layer, @selector(setCornerRadius:), radii.topLeft);
    }
}

- (void)pearsInvalidateLayoutForHierarchyChange
{
    // Adding or removing a child changes the parent's layout inputs and every
    // ancestor's cached subtree state. The layout engine is still incomplete;
    // this maintains the Tahoe dirty-state contract without forcing a flush.
    [self setNeedsLayout:YES];
}

- (NSView *)viewWithTag:(NSInteger)tag
{
    if (tag == -1)
        return nil;
    if ([self respondsToSelector:@selector(tag)]) {
        NSInteger (*getTag)(id, SEL) = (NSInteger (*)(id, SEL))objc_msgSend;
        if (getTag(self, @selector(tag)) == tag)
            return self;
    }
    for (NSView *child in self.subviews) {
        NSView *match = [child viewWithTag:tag];
        if (match != nil)
            return match;
    }
    return nil;
}

static BOOL PearsSubtreeNeedsDisplay(NSView *view,
                                     NSView *__unsafe_unretained *path,
                                     unsigned int depth)
{
    if (view == nil || depth == PEARS_VIEW_COORDINATE_MAX_DEPTH)
        return NO;
    for (unsigned int index = 0; index < depth; ++index)
        if (path[index] == view)
            return NO;
    path[depth] = view;
    if (view.needsDisplay)
        return YES;
    for (NSView *child in view.subviews)
        if (PearsSubtreeNeedsDisplay(child, path, depth + 1))
            return YES;
    return NO;
}

static void PearsClearDisplayNeedsForSubtree(NSView *view,
                                             NSView *__unsafe_unretained *path,
                                             unsigned int depth)
{
    if (view == nil || depth == PEARS_VIEW_COORDINATE_MAX_DEPTH)
        return;
    for (unsigned int index = 0; index < depth; ++index)
        if (path[index] == view)
            return;
    path[depth] = view;
    [view setNeedsDisplay:NO];
    for (NSView *child in view.subviews)
        PearsClearDisplayNeedsForSubtree(child, path, depth + 1);
}

- (void)displayIfNeeded
{
    if (self.isHiddenOrHasHiddenAncestor)
        return;
    // Flush layout before drawing so dirty geometry is reflected in the
    // renderer's immutable hierarchy snapshot.
    if (self.needsLayout) {
        [self layout];
        [self setNeedsLayout:NO];
    }
    NSView *root = self;
    while (root.superview)
        root = root.superview;
    NSResponder *responder = root.nextResponder;
    if ([responder isKindOfClass:[NSWindow class]]) {
        // A window display redraws the complete content tree. Flush once at
        // the root instead of recursively re-entering that same window render.
        NSView *__unsafe_unretained path[PEARS_VIEW_COORDINATE_MAX_DEPTH];
        if (PearsSubtreeNeedsDisplay(root, path, 0))
            [(NSWindow *)responder display];
        // NSWindow's synchronous display entry point has no result value; it
        // is the framework boundary that consumes this subtree's invalidation.
        PearsClearDisplayNeedsForSubtree(root, path, 0);
        return;
    }
    for (NSView *child in self.subviews)
        [child displayIfNeeded];
    if (self.needsDisplay)
        [self display];
}

// A window redraws the entire content tree; detached views draw their bounds.
- (void)display
{
    if (self.isHiddenOrHasHiddenAncestor)
        return;
    NSView *root = self;
    while (root.superview)
        root = root.superview;
    NSResponder *responder = root.nextResponder;
    if ([responder isKindOfClass:[NSWindow class]]) {
        [(NSWindow *)responder display];
    } else {
        [self displayRectIgnoringOpacity:[self pearsDirtyRectForDisplay] inContext:nil];
    }
    _vFlags.needsDisplay = 0;
    objc_setAssociatedObject(self, &PearsViewDirtyRectKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)displayRectIgnoringOpacity:(NSRect)rect inContext:(NSGraphicsContext *)context
{
    if (!isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0)
        return;
    NSRect dirty = NSIntersectionRect(rect, _bounds);
    CGContextRef cgContext = context.CGContext;
    if (cgContext != NULL) {
        CGRect clip = CGContextGetClipBoundingBox(cgContext);
        dirty = NSIntersectionRect(dirty,
            NSMakeRect(clip.origin.x, clip.origin.y, clip.size.width, clip.size.height));
    }
    if (!NSIsEmptyRect(dirty)) {
        NSAppearance *appearance = self.effectiveAppearance;
        [appearance performAsCurrentDrawingAppearance:^{
            if (cgContext != NULL) {
                CGContextSaveGState(cgContext);
                CGContextSetAlpha(cgContext, self.alphaValue);
            }
            [self drawRect:dirty];
            if (cgContext != NULL)
                CGContextRestoreGState(cgContext);
        }];
    }
}

- (void)addSubview:(NSView *)view
{
    if (view == nil || view.superview == self)
        return;
    // A view cannot become its own ancestor. Check before detaching it so a
    // rejected insertion leaves the original hierarchy untouched.
    for (NSView *ancestor = self; ancestor != nil; ancestor = ancestor.superview) {
        if (ancestor == view)
            return;
    }

    // Retain the moving subtree across removal from its previous parent's
    // owning array. This also makes cross-window moves safe when that removal
    // drops the last external reference.
    __attribute__((objc_precise_lifetime)) NSView *keepAlive = view;
    NSWindow *oldWindow = view.window;
    NSWindow *newWindow = self.window;
    BOOL movingWindowContentRoot = oldWindow != nil && oldWindow != newWindow &&
        oldWindow.contentView == view;
    if (movingWindowContentRoot) {
        // NSWindow owns the content-root transition and emits the matching
        // subtree callbacks while clearing its content view. Avoid delivering
        // the callbacks here as well: setContentView:nil is not a raw detach.
        [oldWindow setContentView:nil];
    } else {
        [view pearsDetachFromSuperviewNotifyingWindow:oldWindow != newWindow];
    }
    [view viewWillMoveToSuperview:self];
    if (oldWindow != newWindow)
        [view pearsNotifyWindowTransition:newWindow willMove:YES];
    if (_subviews == nil)
        _subviews = [NSMutableArray new];
    [(NSMutableArray<NSView *> *)_subviews addObject:view];
    view->_superview = self;
    view.nextResponder = self;
    [self pearsInvalidateLayoutForHierarchyChange];
    [self didAddSubview:view];
    [view viewDidMoveToSuperview];
    if (oldWindow != newWindow)
        [view pearsNotifyWindowTransition:newWindow willMove:NO];
    if (oldWindow.autorecalculatesKeyViewLoop)
        [oldWindow recalculateKeyViewLoop];
    if (newWindow.autorecalculatesKeyViewLoop && newWindow != oldWindow)
        [newWindow recalculateKeyViewLoop];
    // Both parents can expose different pixels after transfer; the child can
    // also have pending drawing that was skipped while detached or hidden.
    [self setNeedsDisplay:YES];
    [view setNeedsDisplay:YES];
    (void)keepAlive;
}

- (void)removeFromSuperview
{
    [self pearsDetachFromSuperviewNotifyingWindow:YES];
}

- (void)pearsDetachFromSuperviewNotifyingWindow:(BOOL)notifyWindow
{
    NSView *parent = _superview;
    if (parent == nil)
        return;
    // Keep the child alive while its parent drops the owning reference.
    __attribute__((objc_precise_lifetime)) NSView *keepAlive = self;
    (void)keepAlive;
    NSWindow *oldWindow = self.window;
    [self viewWillMoveToSuperview:nil];
    if (notifyWindow && oldWindow != nil)
        [self pearsNotifyWindowTransition:nil willMove:YES];
    [parent willRemoveSubview:self];
    if (self.nextResponder == parent)
        self.nextResponder = nil;
    _superview = nil;
    [(NSMutableArray<NSView *> *)parent->_subviews removeObjectIdenticalTo:self];
    [parent pearsInvalidateLayoutForHierarchyChange];
    [self viewDidMoveToSuperview];
    if (notifyWindow && oldWindow != nil)
        [self pearsNotifyWindowTransition:nil willMove:NO];
    if (notifyWindow && oldWindow.autorecalculatesKeyViewLoop)
        [oldWindow recalculateKeyViewLoop];
    [parent setNeedsDisplay:YES];
}

- (void)pearsNotifyWindowTransition:(NSWindow *)window willMove:(BOOL)willMove
{
    // Snapshot direct children before calling this view's client hook so a
    // hook cannot invalidate the iteration or skip an existing child.
    NSArray<NSView *> *children = self.subviews;
    if (willMove)
        [self viewWillMoveToWindow:window];
    else
        [self viewDidMoveToWindow];
    for (NSView *child in children)
        [child pearsNotifyWindowTransition:window willMove:willMove];
}

- (void)layout
{
    // The base layout is a no-op; subclasses tile content here.
}

- (void)resizeSubviewsWithOldSize:(NSSize)oldSize
{
    NSRect oldBounds = _bounds;
    oldBounds.size = oldSize;
    [self pearsResizeSubviewsFromBounds:oldBounds toBounds:_bounds];
}

- (void)resizeWithOldSuperviewSize:(NSSize)oldSize
{
    (void)oldSize;
    // TODO: Frame resizing from an old superview size requires AppKit's
    // autoresizing-mask distribution rules and is not yet independently verified.
}

- (void)renewGState
{
    CALayer *layer = self.layer;
    if (layer != nil) {
        [self pearsUpdateLayerGeometry];
        [self pearsUpdateLayerCorners];
        // Layer-backed descendants track their host geometry even when the
        // root's graphics state is renewed independently.
        for (NSView *child in [self.subviews copy])
            if (child.layer != nil)
                [child renewGState];
        return;
    }
    SEL renewSelector = NSSelectorFromString(@"_renewGStateForView:");
    NSWindow *window = self.window;
    if (window != nil && [window respondsToSelector:renewSelector]) {
        void (*renew)(id, SEL, id) = (void (*)(id, SEL, id))objc_msgSend;
        renew(window, renewSelector, self);
    }
}

- (void)viewDidChangeEffectiveAppearance
{
    // Invalidate the cached result before notifying clients: descendants may
    // immediately ask for effectiveAppearance from their callback.
    _cachedEffectiveAppearanceIsValid = 0;
    _hasCachedEffectiveContentStyle = 0;
    _needsUpdateVibrancy = 1;
    if ([objc_getAssociatedObject(self, &PearsViewAppearancePropagationKey) boolValue])
        return;
    objc_setAssociatedObject(self, &PearsViewAppearancePropagationKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    @try {
        for (NSView *child in [self.subviews copy])
            [child viewDidChangeEffectiveAppearance];
        [self setNeedsDisplay:YES];
        [self setNeedsLayout:YES];
    } @finally {
        objc_setAssociatedObject(self, &PearsViewAppearancePropagationKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (NSAppearance *)appearance
{
    return objc_getAssociatedObject(self, &PearsViewAppearanceKey);
}

- (NSAppearance *)effectiveAppearance
{
    if (_cachedEffectiveAppearanceIsValid && _cachedEffectiveAppearance != nil)
        return _cachedEffectiveAppearance;
    NSAppearance *resolved = self.appearance;
    if (resolved == nil && self.superview != nil)
        resolved = self.superview.effectiveAppearance;
    if (resolved == nil && self.window != nil)
        resolved = self.window.effectiveAppearance;
    if (resolved == nil)
        resolved = [NSAppearance currentAppearance];
    _cachedEffectiveAppearance = resolved;
    _cachedEffectiveAppearanceIsValid = 1;
    return resolved;
}

- (void)setAppearance:(NSAppearance *)appearance
{
    if (appearance != nil && ![appearance isKindOfClass:[NSAppearance class]])
        return;
    if (self.appearance == appearance)
        return;
    NSAppearance *oldEffective = self.effectiveAppearance;
    objc_setAssociatedObject(self, &PearsViewAppearanceKey, appearance,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _cachedEffectiveAppearanceIsValid = 0;
    if (oldEffective != self.effectiveAppearance)
        [self effectiveAppearanceDidChange];
}

- (void)effectiveAppearanceDidChange
{
    [self viewDidChangeEffectiveAppearance];
}

- (void)viewDidHide
{
    [self setNeedsDisplay:YES];
}

- (void)viewDidUnhide
{
    [self setNeedsDisplay:YES];
}

- (double)cornerRadius
{
    return _cornerRadius;
}

- (void)setCornerRadius:(double)radius
{
    [self _setCornerRadius:radius];
}

- (void)_setCornerRadius:(double)radius
{
    if (!isfinite(radius))
        return;
    if (_cornerRadius == radius)
        return;

    _cornerRadius = radius;
    objc_setAssociatedObject(self, &PearsViewEffectiveCornerRadiiKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // The backing layer's corner shape and Tahoe's constraint-based corner
    // guides must be updated by their full subsystems when those are available.
    [self setNeedsDisplay:YES];
    [self _viewDidChangeEffectiveCornerRadii];
    [self pearsUpdateLayerCorners];
}

- (NSViewCornerConfiguration *)_cornerConfiguration
{
    NSViewCornerConfiguration *configuration =
        objc_getAssociatedObject(self, &PearsViewCornerConfigurationKey);
    if (configuration != nil)
        return configuration;
    _NSCornerRadius *radius = [_NSCornerRadius fixedRadius:_cornerRadius];
    return [NSViewCornerConfiguration configurationWithUniformRadius:radius];
}

- (void)setCornerConfiguration:(NSViewCornerConfiguration *)configuration
{
    if (configuration == nil)
        objc_setAssociatedObject(self, &PearsViewCornerConfigurationKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    else
        objc_setAssociatedObject(self, &PearsViewCornerConfigurationKey,
                                 [configuration copy],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsViewEffectiveCornerRadiiKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
    [self _viewDidChangeEffectiveCornerRadii];
    [self pearsUpdateLayerCorners];
}

- (NSViewCornerRadii *)_effectiveCornerRadii
{
    NSViewCornerRadii *cached =
        objc_getAssociatedObject(self, &PearsViewEffectiveCornerRadiiKey);
    if (cached != nil)
        return cached;

    NSView *container = self.superview;
    NSViewCornerRadii *containerRadii = container._effectiveCornerRadii;
    NSViewCornerRadii *resolved =
        [self._cornerConfiguration _resolvedCornerRadiiForSubviewRect:self.frame
            containerRect:container != nil ? container.bounds : self.frame
            containerCornerRadii:containerRadii isFlipped:self.isFlipped];
    if (resolved == nil)
        resolved = [[NSViewCornerRadii alloc] initWithTopLeft:0.0 topRight:0.0
            bottomLeft:0.0 bottomRight:0.0];
    objc_setAssociatedObject(self, &PearsViewEffectiveCornerRadiiKey, resolved,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return resolved;
}

- (void)_setObservingEffectiveCornerConfiguration:(BOOL)observing
{
    if (_isObservingEffectiveCornerConfiguration == observing)
        return;
    _isObservingEffectiveCornerConfiguration = observing;
    if (observing)
        [_superview _viewDidChangeEffectiveCornerRadii];
}

- (void)_windowChangedKeyState
{
    // A key-state transition can change effective appearance and vibrancy
    // throughout the subtree. Keep traversal robust to callbacks mutating it.
    _cachedEffectiveAppearanceIsValid = 0;
    _hasCachedEffectiveContentStyle = 0;
    _needsUpdateVibrancy = 1;
    [self viewDidChangeEffectiveAppearance];
}

- (void)_viewDidChangeEffectiveCornerRadii
{
    objc_setAssociatedObject(self, &PearsViewEffectiveCornerRadiiKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // Corner configuration may depend on a container's radius. Notify only
    // descendants which opted into that relationship; independent branches
    // are left untouched. The flag matches Tahoe's existing ivar slot.
    NSArray<NSView *> *children = [self.subviews copy];
    for (NSView *child in children) {
        if (child->_isObservingEffectiveCornerConfiguration) {
            [child setNeedsDisplay:YES];
            [child _viewDidChangeEffectiveCornerRadii];
        }
    }
    [self pearsUpdateLayerCorners];
}

- (void)pearsPropagateLayoutDirection:(unsigned int)direction
{
    for (NSView *child in [self.subviews copy]) {
        if (child->_userInterfaceLayoutDirectionPropagatesToDescendants) {
            child->_userInterfaceLayoutDirection = direction;
            [child setNeedsLayout:YES];
            [child setNeedsDisplay:YES];
            [child pearsPropagateLayoutDirection:direction];
        }
    }
}

- (long long)userInterfaceLayoutDirection
{
    return (long long)_userInterfaceLayoutDirection;
}

- (void)setUserInterfaceLayoutDirection:(long long)direction
{
    unsigned int normalized = direction == 1 ? 1U : 0U;
    if (_userInterfaceLayoutDirection == normalized) return;
    _userInterfaceLayoutDirection = normalized;
    if (_userInterfaceLayoutDirectionPropagatesToDescendants)
        [self pearsPropagateLayoutDirection:normalized];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

@end
