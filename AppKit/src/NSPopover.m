// SPDX-License-Identifier: MIT
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSScreen.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNumber.h>
#import <CoreGraphics/CGContext.h>
#include <math.h>
#include <float.h>
#include <objc/message.h>
#include <objc/runtime.h>

@interface NSWindow (NSPopoverLifecycle)
- (void)setFrame:(NSRect)frame display:(BOOL)display;
- (void)setContentSize:(NSSize)size;
- (void)makeKeyAndOrderFront:(id)sender;
- (void)orderOut:(id)sender;
- (void)close;
@end

@interface NSApplication (NSPopoverEventRouting)
- (id)addLocalMonitorForEventsMatchingMask:(NSEventMask)mask
    handler:(NSEvent *(^)(NSEvent *))handler;
- (void)removeMonitor:(id)monitor;
@end

static char NSPopoverMonitorKey;
static char NSPopoverChromeKey;
static char NSPopoverSelectedEdgeKey;

/*
 * NSPopover's preferredEdge is an NSRectEdge: minX=0, minY=1, maxX=2,
 * maxY=3. Chrome uses a separate 1..4 encoding so "no arrow" remains zero.
 */
static NSUInteger NSPopoverChromeEdge(NSPopoverAnchorEdge edge)
{
    switch (edge) {
        case 0: return 1; // NSMinXEdge
        case 1: return 2; // NSMinYEdge
        case 2: return 3; // NSMaxXEdge
        case 3: return 4; // NSMaxYEdge
        default: return 0;
    }
}

@interface NSPopoverChromeView : NSView
@property NSPopoverAnchorEdge edge;
@property BOOL darkAppearance;
@end

@implementation NSPopoverChromeView
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    NSRect bounds = self.bounds;
    if (context == NULL || !isfinite(bounds.size.width) ||
        !isfinite(bounds.size.height) || bounds.size.width <= 0.0 ||
        bounds.size.height <= 0.0)
        return;

    // Tahoe's NSPopover has no style property; its private _NSPopoverFrame
    // draws a system-material surface. This neutral contrast palette is only a
    // host fallback, not a claim of Tahoe's material colors.
    double gray = self.darkAppearance ? 0.82 : 0.22;
    double fillRed = self.darkAppearance ? 0.16 : 0.98;
    double fillGreen = fillRed;
    double fillBlue = self.darkAppearance ? 0.17 : 0.99;
    const double borderAlpha = 0.48;
    CGContextSaveGState(context);
    CGContextSetLineWidth(context, 1.0);
    CGContextSetRGBStrokeColor(context, gray, gray, gray, 0.34);
    CGContextStrokeRect(context, CGRectMake(bounds.origin.x + 0.5,
        bounds.origin.y + 0.5, fmax(0.0, bounds.size.width - 1.0),
        fmax(0.0, bounds.size.height - 1.0)));

    // Edge values 1..4 are left, bottom, right and top. The inset triangle
    // marks the edge facing the anchor without extending beyond view bounds.
    const CGFloat arrowDepth = 9.0;
    const CGFloat halfWidth = 7.0;
    CGFloat midX = bounds.origin.x + bounds.size.width / 2.0;
    CGFloat midY = bounds.origin.y + bounds.size.height / 2.0;
    CGContextBeginPath(context);
    switch (self.edge) {
        case 1: // Anchor is left of the popover.
            CGContextMoveToPoint(context, bounds.origin.x, midY - halfWidth);
            CGContextAddLineToPoint(context, bounds.origin.x + arrowDepth, midY);
            CGContextAddLineToPoint(context, bounds.origin.x, midY + halfWidth);
            break;
        case 2: // Anchor is below the popover.
            CGContextMoveToPoint(context, midX - halfWidth, bounds.origin.y);
            CGContextAddLineToPoint(context, midX, bounds.origin.y + arrowDepth);
            CGContextAddLineToPoint(context, midX + halfWidth, bounds.origin.y);
            break;
        case 3: // Anchor is right of the popover.
            CGContextMoveToPoint(context, bounds.origin.x + bounds.size.width,
                                 midY - halfWidth);
            CGContextAddLineToPoint(context, bounds.origin.x +
                bounds.size.width - arrowDepth, midY);
            CGContextAddLineToPoint(context, bounds.origin.x +
                bounds.size.width, midY + halfWidth);
            break;
        case 4: // Anchor is above the popover.
            CGContextMoveToPoint(context, midX - halfWidth,
                bounds.origin.y + bounds.size.height);
            CGContextAddLineToPoint(context, midX, bounds.origin.y +
                bounds.size.height - arrowDepth);
            CGContextAddLineToPoint(context, midX + halfWidth,
                bounds.origin.y + bounds.size.height);
            break;
        default:
            CGContextRestoreGState(context);
            return;
    }
    CGContextClosePath(context);
    CGContextSetRGBFillColor(context, fillRed, fillGreen, fillBlue, 1.0);
    CGContextFillPath(context);
    CGContextSetRGBStrokeColor(context, gray, gray, gray, borderAlpha);
    CGContextStrokePath(context);
    CGContextRestoreGState(context);
}
@end

NSNotificationName const NSPopoverWillShowNotification =
    @"NSPopoverWillShowNotification";
NSNotificationName const NSPopoverDidShowNotification =
    @"NSPopoverDidShowNotification";
NSNotificationName const NSPopoverWillCloseNotification =
    @"NSPopoverWillCloseNotification";
NSNotificationName const NSPopoverDidCloseNotification =
    @"NSPopoverDidCloseNotification";

@interface NSView (NSPopoverAppearanceForwarding)
- (void)setAppearance:(NSAppearance *)appearance;
@end

enum {
    NSPopoverAnimatesFlag = 1u << 0,
    NSPopoverPositioningRectIsBoundsFlag = 1u << 1,
    NSPopoverRegisteredTransientFlag = 1u << 2,
    NSPopoverRegisteredSemitransientFlag = 1u << 3,
    NSPopoverShownFlag = 1u << 4,
    NSPopoverClosingFlag = 1u << 6,
    NSPopoverDetachedFlag = 1u << 10
};

@implementation NSPopover

+ (NSSize)defaultContentSize
{
    return NSMakeSize(300.0, 200.0);
}

- (NSWindow *)_popoverWindow
{
    return (NSWindow *)_visualRepresentation;
}

- (NSRect)_frameForPositioningRect:(NSRect)anchor
{
    NSSize size = _contentSize;
    if (size.width <= 0.0 || size.height <= 0.0)
        size = NSMakeSize(300.0, 200.0);

    NSRect parent = _positioningWindow.screen.frame;
    if (!isfinite(parent.origin.x) || !isfinite(parent.origin.y) ||
        !isfinite(parent.size.width) || !isfinite(parent.size.height) ||
        parent.size.width <= 0.0 || parent.size.height <= 0.0)
        parent = NSMakeRect(-DBL_MAX / 4.0, -DBL_MAX / 4.0,
                            DBL_MAX / 2.0, DBL_MAX / 2.0);
    size.width = fmin(size.width, parent.size.width);
    size.height = fmin(size.height, parent.size.height);

    // Position each candidate outside the corresponding positioning-view edge.
    NSRect candidates[4];
    candidates[0] = NSMakeRect(anchor.origin.x - size.width,
                               anchor.origin.y + (anchor.size.height - size.height) / 2.0,
                               size.width, size.height);
    candidates[1] = NSMakeRect(anchor.origin.x + (anchor.size.width - size.width) / 2.0,
                               anchor.origin.y - size.height, size.width, size.height);
    candidates[2] = NSMakeRect(anchor.origin.x + anchor.size.width,
                               anchor.origin.y + (anchor.size.height - size.height) / 2.0,
                               size.width, size.height);
    candidates[3] = NSMakeRect(anchor.origin.x + (anchor.size.width - size.width) / 2.0,
                               anchor.origin.y + anchor.size.height, size.width, size.height);
    NSUInteger preferred = _preferredEdge <= 3 ? (NSUInteger)_preferredEdge : 0;
    double bestArea = -1.0;
    NSUInteger selectedEdge = preferred + 1;
    NSRect best = candidates[preferred];
    for (NSUInteger offset = 0; offset < 4; offset++) {
        NSUInteger index = (preferred + offset) % 4;
        NSRect candidate = candidates[index];
        double candidateMaxX = candidate.origin.x + candidate.size.width;
        double candidateMaxY = candidate.origin.y + candidate.size.height;
        double parentMaxX = parent.origin.x + parent.size.width;
        double parentMaxY = parent.origin.y + parent.size.height;
        double width = fmax(0.0, fmin(candidateMaxX, parentMaxX) -
                                  fmax(candidate.origin.x, parent.origin.x));
        double height = fmax(0.0, fmin(candidateMaxY, parentMaxY) -
                                   fmax(candidate.origin.y, parent.origin.y));
        double area = width * height;
        if (area > bestArea) {
            bestArea = area;
            best = candidate;
            selectedEdge = index + 1;
        }
    }
    if (best.origin.x < parent.origin.x)
        best.origin.x = parent.origin.x;
    if (best.origin.x + best.size.width > parent.origin.x + parent.size.width)
        best.origin.x = parent.origin.x + parent.size.width - best.size.width;
    if (best.origin.y < parent.origin.y)
        best.origin.y = parent.origin.y;
    if (best.origin.y + best.size.height > parent.origin.y + parent.size.height)
        best.origin.y = parent.origin.y + parent.size.height - best.size.height;
    objc_setAssociatedObject(self, &NSPopoverSelectedEdgeKey,
                             @(selectedEdge), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return best;
}

- (void)_presentOrRepositionWindow
{
    if (!self.isShown || self.isDetached || _positioningView == nil)
        return;

    NSWindow *parent = _positioningView.window;
    if (parent == nil)
        return;
    _positioningWindow = parent;

    NSWindow *popoverWindow = [self _popoverWindow];
    if (popoverWindow == nil) {
        popoverWindow = [[NSWindow alloc]
            initWithContentRect:NSMakeRect(0.0, 0.0, _contentSize.width, _contentSize.height)
                      styleMask:0
                        backing:NSBackingStoreBuffered
                          defer:NO];
        if (popoverWindow == nil)
            return;
        _visualRepresentation = popoverWindow;
    }

    if ([popoverWindow respondsToSelector:@selector(setAnimates:)])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(popoverWindow,
                                                @selector(setAnimates:),
                                                self.animates);
    // Window shadow configuration is optional in the minimal host ABI.
    if ([popoverWindow respondsToSelector:@selector(setHasShadow:)])
        ((void (*)(id, SEL, BOOL))objc_msgSend)(popoverWindow,
                                                @selector(setHasShadow:), YES);
    NSView *contentView = _contentViewController.viewIfLoaded;
    if (contentView != nil) {
        popoverWindow.contentView = contentView;
        NSPopoverChromeView *chrome =
            objc_getAssociatedObject(self, &NSPopoverChromeKey);
        if (chrome == nil) {
            chrome = [[NSPopoverChromeView alloc] initWithFrame:contentView.bounds];
            chrome.ignoresMouseEvents = YES;
            objc_setAssociatedObject(self, &NSPopoverChromeKey, chrome,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            [contentView addSubview:chrome];
        } else {
            [chrome setFrame:contentView.bounds];
        }
        chrome.darkAppearance = _appearance != nil &&
            [[(id)_appearance description] rangeOfString:@"Dark"
                options:NSCaseInsensitiveSearch].location != NSNotFound;
        [chrome setNeedsDisplay:YES];
    }
    [popoverWindow setContentSize:_contentSize];

    NSRect anchor = [_positioningView convertRect:[self positioningRect] toView:nil];
    anchor = [parent convertRectToScreen:anchor];
    NSRect frame = [self _frameForPositioningRect:anchor];
    NSPopoverChromeView *chrome = objc_getAssociatedObject(self, &NSPopoverChromeKey);
    chrome.edge = [objc_getAssociatedObject(self, &NSPopoverSelectedEdgeKey)
        unsignedIntegerValue];
    [chrome setNeedsDisplay:YES];
    if (self.animates && !popoverWindow.isVisible) {
        NSRect initialFrame = frame;
        switch (NSPopoverChromeEdge(_preferredEdge)) {
            case 1: initialFrame.origin.x -= 8.0; break;
            case 2: initialFrame.origin.y -= 8.0; break;
            case 3: initialFrame.origin.x += 8.0; break;
            case 4: initialFrame.origin.y += 8.0; break;
            default: break;
        }
        [popoverWindow setFrame:initialFrame display:NO];
    }
    [popoverWindow setFrame:frame display:YES];
    [popoverWindow makeKeyAndOrderFront:nil];
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _contentSize = NSMakeSize(300.0, 200.0);
        _flags = NSPopoverAnimatesFlag;
    }
    return self;
}

- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (NSView *)positioningView { return _positioningView; }
- (void)setPositioningView:(NSView *)view
{
    if (_positioningView == view)
        return;
    _positioningView = view;
    _positioningWindow = view.window;
    if (view != nil) {
        _positioningRect = view.bounds;
        _flags |= NSPopoverPositioningRectIsBoundsFlag;
    } else {
        _positioningRect = NSZeroRect;
        _flags &= ~NSPopoverPositioningRectIsBoundsFlag;
    }
    if (self.isShown)
        [self _presentOrRepositionWindow];
}
- (NSWindow *)positioningWindow { return _positioningWindow; }
- (void)setPositioningWindow:(NSWindow *)window { _positioningWindow = window; }
- (NSViewController *)contentViewController { return _contentViewController; }
- (void)setContentViewController:(NSViewController *)controller
{
    if (_contentViewController == controller)
        return;

    NSView *oldContentView = _contentViewController.viewIfLoaded;
    NSWindow *popoverWindow = [self _popoverWindow];
    if (oldContentView != nil && popoverWindow.contentView == oldContentView)
        popoverWindow.contentView = nil;
    _contentViewController = controller;
    // A controller may already own a view before it is assigned. Adopt that
    // view's usable size, but do not let an unloaded/zero-sized view erase the
    // last meaningful size configured by the caller.
    NSView *contentView = controller.viewIfLoaded;
    if (contentView == nil)
        return;

    NSSize viewSize = contentView.frame.size;
    if (isfinite(viewSize.width) && isfinite(viewSize.height) &&
        viewSize.width > 0.0 && viewSize.height > 0.0)
        _contentSize = viewSize;

    if (_appearance != nil) {
        [contentView setAppearance:_appearance];
        [contentView setNeedsDisplay:YES];
    }
    if (self.isShown)
        [self _presentOrRepositionWindow];
}
- (NSPopoverBehavior)behavior { return (NSPopoverBehavior)_behavior; }
- (void)setBehavior:(NSPopoverBehavior)value
{
    if (value > NSPopoverBehaviorSemitransient || _behavior == (long long)value)
        return;
    _behavior = (long long)value;
    // Keep the registration state separate from behavior: Tahoe's transient
    // UI protocol reports registration only after an explicit registration.
    if (self.isShown) {
        [self _setRegisteredTransientBehavior:(long long)value];
    }
}

- (long long)_registeredTransientBehavior
{
    if ((_flags & NSPopoverRegisteredTransientFlag) != 0)
        return NSPopoverBehaviorTransient;
    if ((_flags & NSPopoverRegisteredSemitransientFlag) != 0)
        return NSPopoverBehaviorSemitransient;
    return NSPopoverBehaviorApplicationDefined;
}

- (void)_setRegisteredTransientBehavior:(long long)value
{
    id monitor = objc_getAssociatedObject(self, &NSPopoverMonitorKey);
    if (monitor != nil) {
        [[NSApplication sharedApplication] removeMonitor:monitor];
        objc_setAssociatedObject(self, &NSPopoverMonitorKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    _flags &= ~(NSPopoverRegisteredTransientFlag |
                NSPopoverRegisteredSemitransientFlag);
    if (value == NSPopoverBehaviorTransient)
        _flags |= NSPopoverRegisteredTransientFlag;
    else if (value == NSPopoverBehaviorSemitransient)
        _flags |= NSPopoverRegisteredSemitransientFlag;
    else
        return;

    __weak NSPopover *weakPopover = self;
    NSEventMask mask = (1ULL << NSEventTypeLeftMouseDown) |
        (1ULL << NSEventTypeRightMouseDown) |
        (1ULL << NSEventTypeOtherMouseDown) |
        (1ULL << NSEventTypeKeyDown);
    id newMonitor = [[NSApplication sharedApplication]
        addLocalMonitorForEventsMatchingMask:mask
        handler:^NSEvent *(NSEvent *event) {
            NSPopover *popover = weakPopover;
            if (popover == nil || !popover.isShown || popover.isDetached)
                return event;
            NSWindow *eventWindow = event.window;
            BOOL escapeKey = event.type == NSEventTypeKeyDown &&
                event.keyCode == 53;
            if (event.type == NSEventTypeKeyDown && !escapeKey)
                return event;
            if (!escapeKey && eventWindow == [popover _popoverWindow])
                return event;
            BOOL transient = [popover _registeredTransientBehavior] ==
                NSPopoverBehaviorTransient;
            if (escapeKey ||
                (event.type != NSEventTypeKeyDown &&
                 (transient || eventWindow != popover.positioningWindow)))
                [popover close];
            return event;
        }];
    if (newMonitor != nil)
        objc_setAssociatedObject(self, &NSPopoverMonitorKey, newMonitor,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (long long)_transientBehavior
{
    return self.isShown ? [self _registeredTransientBehavior]
                        : NSPopoverBehaviorApplicationDefined;
}
- (NSAppearance *)appearance { return _appearance; }
- (NSAppearance *)effectiveAppearance { return _appearance; }
- (void)setAppearance:(NSAppearance *)appearance
{
    if (_appearance == appearance)
        return;
    _appearance = appearance;
    NSView *contentView = _contentViewController.viewIfLoaded;
    if (contentView != nil) {
        [contentView setAppearance:appearance];
        [contentView setNeedsDisplay:YES];
    }
    NSWindow *window = [self _popoverWindow];
    if (window != nil && [window.contentView respondsToSelector:@selector(setAppearance:)]) {
        [window.contentView setAppearance:appearance];
        [window.contentView setNeedsDisplay:YES];
    }
    NSPopoverChromeView *chrome = objc_getAssociatedObject(self, &NSPopoverChromeKey);
    chrome.darkAppearance = appearance != nil &&
        [[(id)appearance description] rangeOfString:@"Dark"
            options:NSCaseInsensitiveSearch].location != NSNotFound;
    [chrome setNeedsDisplay:YES];
}
- (BOOL)animates { return (_flags & NSPopoverAnimatesFlag) != 0; }
- (void)setAnimates:(BOOL)value
{
    if (value) _flags |= NSPopoverAnimatesFlag;
    else _flags &= ~NSPopoverAnimatesFlag;
}
- (NSSize)contentSize { return _contentSize; }
- (void)setContentSize:(NSSize)value
{
    // Reject invalid dimensions rather than propagating NaNs or negative
    // sizes into the content view and any future popover window geometry.
    if (!isfinite(value.width) || !isfinite(value.height) ||
        value.width < 0.0 || value.height < 0.0)
        return;
    if (NSEqualSizes(_contentSize, value))
        return;
    _contentSize = value;
    NSView *contentView = _contentViewController.viewIfLoaded;
    if (contentView != nil)
        [contentView setFrameSize:value];
    if (self.isShown)
        [self _presentOrRepositionWindow];
}
- (NSRect)positioningRect
{
    // Bounds-relative anchors follow resizing and scrolling without adding
    // state to the Tahoe-compatible ivar layout.
    if ((_flags & NSPopoverPositioningRectIsBoundsFlag) != 0 &&
        _positioningView != nil)
        return _positioningView.bounds;
    return _positioningRect;
}
- (void)setPositioningRect:(NSRect)value
{
    if (!isfinite(value.origin.x) || !isfinite(value.origin.y) ||
        !isfinite(value.size.width) || !isfinite(value.size.height) ||
        value.size.width < 0.0 || value.size.height < 0.0)
        return;
    NSView *view = _positioningView;
    BOOL tracksViewBounds = view != nil && NSEqualRects(value, view.bounds);
    _positioningRect = value;
    if (tracksViewBounds)
        _flags |= NSPopoverPositioningRectIsBoundsFlag;
    else
        _flags &= ~NSPopoverPositioningRectIsBoundsFlag;
    if (self.isShown)
        [self _presentOrRepositionWindow];
}
- (NSPopoverAnchorEdge)anchorEdge { return _preferredEdge; }
- (void)setAnchorEdge:(NSPopoverAnchorEdge)value
{
    if (_preferredEdge == value)
        return;
    _preferredEdge = value;
    if (self.isShown)
        [self _presentOrRepositionWindow];
}
- (BOOL)isShown { return (_flags & NSPopoverShownFlag) != 0; }
- (BOOL)isDetached { return (_flags & NSPopoverDetachedFlag) != 0; }
- (BOOL)hasFullSizeContent { return _hasFullSizeContent != 0; }
- (void)setHasFullSizeContent:(BOOL)value
{
    _hasFullSizeContent = value != 0;
    NSView *contentView = _contentViewController.viewIfLoaded;
    if (contentView != nil)
        [contentView setNeedsDisplay:YES];
}

- (void)detach
{
    if (!self.isShown || self.isDetached || (_flags & NSPopoverClosingFlag) != 0)
        return;

    id<NSPopoverDelegate> delegate = _delegate;
    SEL shouldDetachSelector = @selector(popoverShouldDetach:);
    if ([delegate respondsToSelector:shouldDetachSelector] &&
        ![delegate popoverShouldDetach:self])
        return;
    // Delegate callbacks may synchronously close or otherwise end the shown
    // lifecycle. Do not continue the detach handshake from stale state.
    if (!self.isShown || self.isDetached ||
        (_flags & NSPopoverClosingFlag) != 0)
        return;

    // Tahoe delegates the actual window conversion to the delegate-provided
    // detachableWindowForPopover: object; without one, detachment is refused.
    SEL detachableWindowSelector = @selector(detachableWindowForPopover:);
    if (![delegate respondsToSelector:detachableWindowSelector])
        return;
    NSWindow *detachedWindow = [delegate detachableWindowForPopover:self];
    if (detachedWindow == nil)
        return;
    // The window-provider callback is reentrant too; it can close the popover
    // while returning a non-nil window.
    if (!self.isShown || self.isDetached ||
        (_flags & NSPopoverClosingFlag) != 0)
        return;

    NSWindow *popoverWindow = [self _popoverWindow];
    NSView *contentView = popoverWindow.contentView;
    if (contentView != nil)
        detachedWindow.contentView = contentView;
    if (popoverWindow != nil && popoverWindow != detachedWindow)
        [popoverWindow orderOut:nil];
    _visualRepresentation = detachedWindow;
    [detachedWindow setContentSize:_contentSize];
    [detachedWindow makeKeyAndOrderFront:nil];
    _flags |= NSPopoverDetachedFlag;
    SEL didDetachSelector = @selector(popoverDidDetach:);
    if ([delegate respondsToSelector:didDetachSelector])
        [delegate popoverDidDetach:self];
}

- (void)showRelativeToRect:(NSRect)rect
                    ofView:(NSView *)view
             preferredEdge:(NSPopoverAnchorEdge)edge
{
    if (view == nil || (_flags & NSPopoverClosingFlag) != 0)
        return;

    BOOL wasShown = self.isShown;
    BOOL tracksViewBounds = NSEqualRects(rect, view.bounds);
    _positioningRect = rect;
    if (tracksViewBounds)
        _flags |= NSPopoverPositioningRectIsBoundsFlag;
    else
        _flags &= ~NSPopoverPositioningRectIsBoundsFlag;
    _positioningView = view;
    _positioningWindow = view.window;
    _preferredEdge = edge;
    if (wasShown && !self.isDetached) {
        // A second show request for a visible, attached popover updates only
        // its anchor and content configuration; it is not another lifecycle.
        [self _presentOrRepositionWindow];
        return;
    }
    if (self.isDetached) {
        // Re-presenting a detached popover returns it to anchored presentation.
        _flags &= ~NSPopoverDetachedFlag;
        _flags &= ~NSPopoverShownFlag;
    }
    // Keep appearance consistent before the delegate observes presentation.
    NSView *contentView = _contentViewController.viewIfLoaded;
    if (_appearance != nil && contentView != nil)
        [contentView setAppearance:_appearance];
    if (_contentSize.width <= 0.0 || _contentSize.height <= 0.0)
        _contentSize = NSMakeSize(300.0, 200.0);
    id<NSPopoverDelegate> delegate = _delegate;
    // Publish the shown state before notifying the delegate. A delegate may
    // synchronously request another presentation from popoverWillShow:.
    _flags |= NSPopoverShownFlag;
    [self _setRegisteredTransientBehavior:_behavior];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSPopoverWillShowNotification object:self];
    if ([delegate respondsToSelector:@selector(popoverWillShow:)])
        [delegate popoverWillShow:self];
    // The will-show callback is allowed to close the popover. Do not report a
    // completed presentation if that callback already ended this lifecycle.
    if (!self.isShown)
        return;
    [self _presentOrRepositionWindow];
    if ([delegate respondsToSelector:@selector(popoverDidShow:)])
        [delegate popoverDidShow:self];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSPopoverDidShowNotification object:self];
}

- (void)showRelativeToToolbarItem:(id)item
{
    SEL viewSelector = NSSelectorFromString(@"view");
    NSView *view = [item respondsToSelector:viewSelector] ?
        ((id (*)(id, SEL))objc_msgSend)(item, viewSelector) : nil;
    if (![view isKindOfClass:[NSView class]]) {
        // TODO: Tahoe's toolbar-item anchor may be a private view not exposed by
        // the host ABI; preserve the current presentation when it is unavailable.
        return;
    }
    [self showRelativeToRect:view.bounds ofView:view preferredEdge:3];
}

- (void)close
{
    if (!self.isShown || (_flags & NSPopoverClosingFlag) != 0)
        return;

    id<NSPopoverDelegate> delegate = _delegate;
    if ([delegate respondsToSelector:@selector(popoverShouldClose:)] &&
        ![delegate popoverShouldClose:self])
        return;
    if (!self.isShown || (_flags & NSPopoverClosingFlag) != 0)
        return;

    _flags |= NSPopoverClosingFlag;
    [self _setRegisteredTransientBehavior:NSPopoverBehaviorApplicationDefined];
    NSWindow *popoverWindow = [self _popoverWindow];
    if (popoverWindow != nil)
        [popoverWindow orderOut:nil];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSPopoverWillCloseNotification object:self];
    if ([delegate respondsToSelector:@selector(popoverWillClose:)])
        [delegate popoverWillClose:self];
    // Close callbacks can reenter showRelativeToRect:. Do not tear down the
    // newer lifecycle created by the callback.
    if ((_flags & NSPopoverClosingFlag) == 0)
        return;
    _flags &= ~(NSPopoverShownFlag | NSPopoverDetachedFlag);
    _positioningView = nil;
    _positioningWindow = nil;
    _positioningRect = NSZeroRect;
    if ([delegate respondsToSelector:@selector(popoverDidClose:)])
        [delegate popoverDidClose:self];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSPopoverDidCloseNotification object:self];
    _flags &= ~NSPopoverClosingFlag;
}
@end
