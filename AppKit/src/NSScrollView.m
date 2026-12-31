// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSScroller.h>
#import <AppKit/NSRulerView.h>
#import <math.h>
#import <dispatch/dispatch.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char NSScrollViewLiveScrollGenerationKey;
static char NSScrollViewBackgroundColorKey;
static char NSScrollViewDrawsBackgroundKey;
static char NSScrollViewVerticalIndicatorKey;
static char NSScrollViewHorizontalIndicatorKey;
static char NSScrollViewScrollerStyleKey;
static char NSScrollViewOverlayGenerationKey;
static char NSScrollViewOverlayVisibleKey;
static char NSScrollViewHorizontalElasticityKey;
static char NSScrollViewVerticalElasticityKey;
static char NSScrollViewElasticityGenerationKey;
static char NSScrollViewElasticityVelocityKey;
static const int64_t NSScrollViewLiveScrollIdleNanoseconds = 150 * NSEC_PER_MSEC;
static const int64_t NSScrollViewOverlayIdleNanoseconds = 900 * NSEC_PER_MSEC;
static const int64_t NSScrollViewOverlayFadeIntervalNanoseconds = 50 * NSEC_PER_MSEC;
static const NSUInteger NSScrollViewOverlayFadeSteps = 8;
static const double NSScrollViewIndicatorThickness = 13.0;

@interface PearsScrollIndicatorView : NSView {
    __weak NSScrollView *_scrollView;
    BOOL _vertical;
    BOOL _isDraggingThumb;
    double _overlayAlpha;
    double _dragOffset;
}
- (instancetype)initWithScrollView:(NSScrollView *)scrollView vertical:(BOOL)vertical;
- (void)pearsSetOverlayAlpha:(double)alpha;
- (double)pearsOverlayAlpha;
- (BOOL)pearsBeginTrackingAtPoint:(NSPoint)point;
- (BOOL)pearsDragToPoint:(NSPoint)point;
- (void)pearsEndTracking;
@end

@implementation PearsScrollIndicatorView
- (instancetype)initWithScrollView:(NSScrollView *)scrollView vertical:(BOOL)vertical
{
    self = [super initWithFrame:NSZeroRect];
    if (self != nil) {
        _scrollView = scrollView;
        _vertical = vertical;
        _overlayAlpha = 1.0;
    }
    return self;
}
- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    NSRect bounds = self.bounds;
    if (NSWidth(bounds) <= 0.0 || NSHeight(bounds) <= 0.0)
        return;
    NSScrollView *scrollView = _scrollView;
    if (scrollView.scrollerStyle == NSScrollerStyleLegacy) {
        [[NSColor grayColor] setFill];
        NSRectFill(bounds);
    }
    NSClipView *clipView = scrollView.contentView;
    NSView *documentView = clipView.documentView;
    if (clipView == nil || documentView == nil)
        return;
    NSRect visibleRect = clipView.documentVisibleRect;
    NSSize documentSize = clipView.contentSize;
    NSRect documentBounds = clipView.documentRect;
    double documentExtent = _vertical ? documentSize.height :
                                        documentSize.width;
    double visibleExtent = _vertical ? visibleRect.size.height :
                                       visibleRect.size.width;
    double documentOrigin = _vertical ? documentBounds.origin.y :
                                        documentBounds.origin.x;
    double visibleOrigin = _vertical ? visibleRect.origin.y :
                                       visibleRect.origin.x;
    double trackLength = _vertical ? NSHeight(bounds) : NSWidth(bounds);
    if (!isfinite(documentExtent) || documentExtent <= 0.0 ||
        !isfinite(visibleExtent) || visibleExtent <= 0.0 ||
        !isfinite(trackLength) || trackLength <= 0.0)
        return;

    double thumbLength = fmin(trackLength,
        fmax(18.0, trackLength * fmin(1.0, visibleExtent / documentExtent)));
    double scrollableExtent = fmax(0.0, documentExtent - visibleExtent);
    double progress = scrollableExtent <= 0.0 ? 0.0 :
        fmin(1.0, fmax(0.0, (visibleOrigin - documentOrigin) / scrollableExtent));
    double thumbOrigin = (trackLength - thumbLength) * progress;
    NSRect thumb = _vertical ?
        NSMakeRect(NSMinX(bounds) + 3.0, NSMinY(bounds) + thumbOrigin,
                   fmax(0.0, NSWidth(bounds) - 6.0), thumbLength) :
        NSMakeRect(NSMinX(bounds) + thumbOrigin, NSMinY(bounds) + 3.0,
                   thumbLength, fmax(0.0, NSHeight(bounds) - 6.0));
    NSColor *thumbColor = scrollView.scrollerStyle == NSScrollerStyleOverlay ?
        [NSColor colorWithCalibratedWhite:0.45 alpha:0.78 * _overlayAlpha] :
        [NSColor blackColor];
    [thumbColor setFill];
    NSRectFill(thumb);
}
- (void)pearsSetOverlayAlpha:(double)alpha
{
    if (!isfinite(alpha))
        alpha = 0.0;
    alpha = fmin(1.0, fmax(0.0, alpha));
    if (fabs(_overlayAlpha - alpha) < 0.001)
        return;
    _overlayAlpha = alpha;
    [self setNeedsDisplay:YES];
}
- (double)pearsOverlayAlpha
{
    return _overlayAlpha;
}
- (BOOL)pearsBeginTrackingAtPoint:(NSPoint)point
{
    [self pearsEndTracking];
    NSScrollView *scrollView = _scrollView;
    NSClipView *clipView = scrollView.contentView;
    NSView *documentView = clipView.documentView;
    if (clipView == nil || documentView == nil)
        return NO;

    NSRect track = self.bounds;
    NSRect visibleRect = clipView.documentVisibleRect;
    NSRect documentBounds = clipView.documentRect;
    NSSize documentSize = clipView.contentSize;
    double documentExtent = _vertical ? documentSize.height : documentSize.width;
    double visibleExtent = _vertical ? visibleRect.size.height :
                                       visibleRect.size.width;
    double documentOrigin = _vertical ? documentBounds.origin.y : documentBounds.origin.x;
    double visibleOrigin = _vertical ? visibleRect.origin.y : visibleRect.origin.x;
    double trackLength = _vertical ? NSHeight(track) : NSWidth(track);
    if (!isfinite(documentExtent) || documentExtent <= visibleExtent ||
        visibleExtent <= 0.0 || trackLength <= 0.0)
        return NO;

    double thumbLength = fmin(trackLength,
        fmax(18.0, trackLength * fmin(1.0, visibleExtent / documentExtent)));
    double scrollableExtent = documentExtent - visibleExtent;
    double progress = fmin(1.0, fmax(0.0,
        (visibleOrigin - documentOrigin) / scrollableExtent));
    double thumbOrigin = (trackLength - thumbLength) * progress;
    double pointAlongTrack = _vertical ? point.y - NSMinY(track) :
                                         point.x - NSMinX(track);
    if (pointAlongTrack >= thumbOrigin &&
        pointAlongTrack <= thumbOrigin + thumbLength) {
        _isDraggingThumb = YES;
        _dragOffset = pointAlongTrack - thumbOrigin;
        return YES;
    }

    double pageDirection = pointAlongTrack < thumbOrigin ? -1.0 : 1.0;
    double page = fmax(1.0, visibleExtent * 0.9) * pageDirection;
    NSPoint destination = clipView.bounds.origin;
    if (_vertical)
        destination.y += page;
    else
        destination.x += page;
    [scrollView scrollClipView:clipView toPoint:destination];
    [self setNeedsDisplay:YES];
    return YES;
}
- (BOOL)pearsDragToPoint:(NSPoint)point
{
    if (!_isDraggingThumb)
        return NO;
    NSScrollView *scrollView = _scrollView;
    NSClipView *clipView = scrollView.contentView;
    NSView *documentView = clipView.documentView;
    if (clipView == nil || documentView == nil)
        return NO;

    NSRect track = self.bounds;
    NSRect visibleRect = clipView.documentVisibleRect;
    NSRect documentBounds = clipView.documentRect;
    NSSize documentSize = clipView.contentSize;
    double documentExtent = _vertical ? documentSize.height : documentSize.width;
    double visibleExtent = _vertical ? visibleRect.size.height :
                                       visibleRect.size.width;
    double documentOrigin = _vertical ? documentBounds.origin.y : documentBounds.origin.x;
    double trackLength = _vertical ? NSHeight(track) : NSWidth(track);
    if (!isfinite(documentExtent) || documentExtent <= visibleExtent ||
        visibleExtent <= 0.0 || trackLength <= 0.0)
        return NO;

    double thumbLength = fmin(trackLength,
        fmax(18.0, trackLength * fmin(1.0, visibleExtent / documentExtent)));
    double movableTrack = fmax(0.0, trackLength - thumbLength);
    if (movableTrack <= 0.0)
        return NO;
    double pointAlongTrack = _vertical ? point.y - NSMinY(track) :
                                         point.x - NSMinX(track);
    double thumbOrigin = fmin(movableTrack,
        fmax(0.0, pointAlongTrack - _dragOffset));
    double progress = thumbOrigin / movableTrack;
    double destinationOrigin = documentOrigin +
        progress * (documentExtent - visibleExtent);
    NSPoint destination = clipView.bounds.origin;
    if (_vertical)
        destination.y = destinationOrigin;
    else
        destination.x = destinationOrigin;
    [scrollView scrollClipView:clipView toPoint:destination];
    [self setNeedsDisplay:YES];
    return YES;
}
- (void)pearsEndTracking
{
    _isDraggingThumb = NO;
    _dragOffset = 0.0;
}
- (void)mouseDown:(NSEvent *)event
{
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    (void)[self pearsBeginTrackingAtPoint:point];
}
- (void)mouseDragged:(NSEvent *)event
{
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    (void)[self pearsDragToPoint:point];
}
- (void)mouseUp:(NSEvent *)event
{
    (void)event;
    [self pearsEndTracking];
}
@end

static PearsScrollIndicatorView *NSScrollViewIndicator(NSScrollView *scrollView,
                                                        BOOL vertical,
                                                        BOOL create)
{
    char *key = vertical ? &NSScrollViewVerticalIndicatorKey :
                           &NSScrollViewHorizontalIndicatorKey;
    PearsScrollIndicatorView *indicator = objc_getAssociatedObject(scrollView, key);
    if (indicator == nil && create) {
        indicator = [[PearsScrollIndicatorView alloc]
            initWithScrollView:scrollView vertical:vertical];
        objc_setAssociatedObject(scrollView, key, indicator,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return indicator;
}

static unsigned long long NSScrollViewAdvanceOverlayGeneration(NSScrollView *scrollView)
{
    @synchronized (scrollView) {
        NSNumber *stored = objc_getAssociatedObject(scrollView,
                                                     &NSScrollViewOverlayGenerationKey);
        unsigned long long generation = stored.unsignedLongLongValue + 1;
        if (generation == 0)
            generation = 1;
        objc_setAssociatedObject(scrollView, &NSScrollViewOverlayGenerationKey,
                                 @(generation), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return generation;
    }
}

static void NSScrollViewFadeOverlay(NSScrollView *scrollView,
                                    unsigned long long generation,
                                    NSUInteger step)
{
    if (scrollView == nil ||
        scrollView.scrollerStyle != NSScrollerStyleOverlay)
        return;
    NSNumber *stored = objc_getAssociatedObject(
        scrollView, &NSScrollViewOverlayGenerationKey);
    if (stored.unsignedLongLongValue != generation)
        return;

    PearsScrollIndicatorView *vertical = NSScrollViewIndicator(scrollView, YES, NO);
    PearsScrollIndicatorView *horizontal = NSScrollViewIndicator(scrollView, NO, NO);
    if (step >= NSScrollViewOverlayFadeSteps) {
        objc_setAssociatedObject(scrollView, &NSScrollViewOverlayVisibleKey, @NO,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [vertical pearsSetOverlayAlpha:0.0];
        [horizontal pearsSetOverlayAlpha:0.0];
        [vertical setHidden:YES];
        [horizontal setHidden:YES];
        return;
    }

    double alpha = 1.0 - (double)(step + 1) /
                           (double)NSScrollViewOverlayFadeSteps;
    [vertical pearsSetOverlayAlpha:alpha];
    [horizontal pearsSetOverlayAlpha:alpha];
    __weak NSScrollView *weakScrollView = scrollView;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 NSScrollViewOverlayFadeIntervalNanoseconds),
                   dispatch_get_main_queue(), ^{
        NSScrollView *currentScrollView = weakScrollView;
        if (currentScrollView != nil)
            NSScrollViewFadeOverlay(currentScrollView, generation, step + 1);
    });
}

static NSScrollerStyle NSScrollViewStyle(NSScrollView *scrollView)
{
    NSNumber *stored = objc_getAssociatedObject(scrollView,
                                                 &NSScrollViewScrollerStyleKey);
    return (NSScrollerStyle)stored.longLongValue;
}

static unsigned long long NSScrollViewAdvanceLiveScrollGeneration(NSScrollView *scrollView)
{
    @synchronized (scrollView) {
        NSNumber *stored = objc_getAssociatedObject(scrollView,
                                                     &NSScrollViewLiveScrollGenerationKey);
        unsigned long long generation = stored.unsignedLongLongValue + 1;
        if (generation == 0)
            generation = 1;
        objc_setAssociatedObject(scrollView, &NSScrollViewLiveScrollGenerationKey,
                                 @(generation), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return generation;
    }
}

static void NSScrollViewScheduleElasticitySpring(NSScrollView *scrollView)
{
    NSNumber *stored = objc_getAssociatedObject(scrollView, &NSScrollViewElasticityGenerationKey);
    unsigned long long generation = stored.unsignedLongLongValue + 1;
    objc_setAssociatedObject(scrollView, &NSScrollViewElasticityGenerationKey, @(generation),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    __weak NSScrollView *weakScrollView = scrollView;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 16 * NSEC_PER_MSEC),
                   dispatch_get_main_queue(), ^{
        NSScrollView *current = weakScrollView;
        NSNumber *currentGeneration = current == nil ? nil :
            objc_getAssociatedObject(current, &NSScrollViewElasticityGenerationKey);
        if (current == nil || currentGeneration.unsignedLongLongValue != generation)
            return;
        NSClipView *clip = current.contentView;
        NSRect document = clip.documentRect;
        NSRect bounds = clip.bounds;
        NSEdgeInsets insets = clip.contentInsets;
        NSPoint target = bounds.origin;
        double minX = NSMinX(document) - fmax(0.0, insets.left);
        double minY = NSMinY(document) - fmax(0.0, insets.bottom);
        double maxX = fmax(minX, NSMaxX(document) - NSWidth(bounds) +
                                  fmax(0.0, insets.right));
        double maxY = fmax(minY, NSMaxY(document) - NSHeight(bounds) +
                                  fmax(0.0, insets.top));
        target.x = fmin(maxX, fmax(minX, target.x));
        target.y = fmin(maxY, fmax(minY, target.y));
        // Damped spring: retain velocity across samples, with exponential
        // decay and a bounded step to avoid frame-rate-dependent overshoot.
        NSValue *velocityValue = objc_getAssociatedObject(
            current, &NSScrollViewElasticityVelocityKey);
        NSPoint velocity = NSZeroPoint;
        if (velocityValue != nil)
            [velocityValue getValue:&velocity];
        NSPoint displacement = NSMakePoint(bounds.origin.x - target.x,
                                           bounds.origin.y - target.y);
        velocity.x = velocity.x * 0.62 - displacement.x * 0.24;
        velocity.y = velocity.y * 0.62 - displacement.y * 0.24;
        NSPoint next = NSMakePoint(bounds.origin.x + velocity.x,
                                   bounds.origin.y + velocity.y);
        objc_setAssociatedObject(current, &NSScrollViewElasticityVelocityKey,
                                 [NSValue valueWithBytes:&velocity
                                                objCType:@encode(NSPoint)],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (fabs(next.x - target.x) < 0.5 && fabs(next.y - target.y) < 0.5)
            next = target;
        [clip _setDontConstrainScroll:YES];
        [clip setBoundsOrigin:next];
        [clip _setDontConstrainScroll:NO];
        if (next.x != target.x || next.y != target.y)
            NSScrollViewScheduleElasticitySpring(current);
        else
            objc_setAssociatedObject(current, &NSScrollViewElasticityVelocityKey,
                                     nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    });
}

@implementation NSScrollView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        NSClipView *contentView = [[NSClipView alloc] initWithFrame:self.bounds];
        [self setContentView:contentView];
    }
    return self;
}

- (NSClipView *)contentView { return _contentView; }
- (void)setContentView:(NSClipView *)contentView
{
    if (_contentView == contentView)
        return;
    [_contentView removeFromSuperview];
    _contentView = contentView;
    if (contentView != nil) {
        contentView.frame = self.bounds;
        [self addSubview:contentView];
    }
    [self tile];
    [self setNeedsDisplay:YES];
}

- (NSView *)documentView { return _contentView.documentView; }
- (void)setDocumentView:(NSView *)documentView
{
    [_contentView setDocumentView:documentView];
    [self tile];
    [self setNeedsDisplay:YES];
}
- (BOOL)hasVerticalScroller { return _sFlags.vScrollerRequired; }
- (void)setHasVerticalScroller:(BOOL)flag
{
    _sFlags.vScrollerRequired = flag != NO;
    [self tile];
}
- (BOOL)hasHorizontalScroller { return _sFlags.hScrollerRequired; }
- (void)setHasHorizontalScroller:(BOOL)flag
{
    _sFlags.hScrollerRequired = flag != NO;
    [self tile];
}
- (NSScroller *)verticalScroller { return _vScroller; }
- (void)setVerticalScroller:(NSScroller *)scroller
{
    if (_vScroller == scroller)
        return;
    [_vScroller removeFromSuperview];
    _vScroller = scroller;
    if (scroller != nil) {
        scroller.frame = NSMakeRect(0.0, 0.0, 0.0, 1.0);
        [scroller setScrollerStyle:self.scrollerStyle];
        scroller.target = self;
        scroller.action = @selector(_scrollScroller:);
        [self addSubview:scroller];
    }
    _sFlags.vScrollerRequired = scroller != nil;
    [self tile];
}
- (NSScroller *)horizontalScroller { return _hScroller; }
- (void)setHorizontalScroller:(NSScroller *)scroller
{
    if (_hScroller == scroller)
        return;
    [_hScroller removeFromSuperview];
    _hScroller = scroller;
    if (scroller != nil) {
        scroller.frame = NSMakeRect(0.0, 0.0, 1.0, 0.0);
        [scroller setScrollerStyle:self.scrollerStyle];
        scroller.target = self;
        scroller.action = @selector(_scrollScroller:);
        [self addSubview:scroller];
    }
    _sFlags.hScrollerRequired = scroller != nil;
    [self tile];
}
- (BOOL)autohidesScrollers { return _sFlags.autohidesScrollers; }
- (void)setAutohidesScrollers:(BOOL)flag
{
    _sFlags.autohidesScrollers = flag != NO;
    [self tile];
}
- (BOOL)autoforwardsScrollWheelEvents
{
    return _sFlags.autoforwardsScrollWheelEvents != 0;
}
- (id<NSScrollViewDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSScrollViewDelegate>)delegate { _delegate = delegate; }
- (BOOL)hasHorizontalRuler { return _sFlags.hasHorizontalRuler != 0; }
- (BOOL)hasVerticalRuler { return _sFlags.hasVerticalRuler != 0; }
- (BOOL)isRulersVisible { return _sFlags.showRulers != 0; }
- (BOOL)rulersVisible { return _sFlags.showRulers != 0; }
- (void)setHasHorizontalRuler:(BOOL)flag
{
    _sFlags.hasHorizontalRuler = flag != NO;
    [self tile];
}
- (void)setHasVerticalRuler:(BOOL)flag
{
    _sFlags.hasVerticalRuler = flag != NO;
    [self tile];
}
- (void)setRulersVisible:(BOOL)flag
{
    _sFlags.showRulers = flag != NO;
    [self tile];
}
- (NSRulerView *)horizontalRulerView { return _horizontalRuler; }
- (void)setHorizontalRulerView:(NSRulerView *)rulerView
{
    if (_horizontalRuler == rulerView)
        return;
    [_horizontalRuler removeFromSuperview];
    _horizontalRuler = rulerView;
    if (rulerView != nil) {
        rulerView.scrollView = self;
        rulerView.orientation = 0;
        rulerView.clientView = self.documentView;
        [self addSubview:rulerView];
    }
    _sFlags.hasHorizontalRuler = rulerView != nil;
    [self tile];
}
- (NSRulerView *)verticalRulerView { return _verticalRuler; }
- (void)setVerticalRulerView:(NSRulerView *)rulerView
{
    if (_verticalRuler == rulerView)
        return;
    [_verticalRuler removeFromSuperview];
    _verticalRuler = rulerView;
    if (rulerView != nil) {
        rulerView.scrollView = self;
        rulerView.orientation = 1;
        rulerView.clientView = self.documentView;
        [self addSubview:rulerView];
    }
    _sFlags.hasVerticalRuler = rulerView != nil;
    [self tile];
}
- (void)setAutoforwardsScrollWheelEvents:(BOOL)flag
{
    _sFlags.autoforwardsScrollWheelEvents = flag != NO;
}
- (NSScrollerStyle)scrollerStyle
{
    return NSScrollViewStyle(self);
}

- (NSScrollElasticity)horizontalScrollElasticity
{
    NSNumber *value = objc_getAssociatedObject(self, &NSScrollViewHorizontalElasticityKey);
    return value == nil ? NSScrollElasticityAutomatic : (NSScrollElasticity)value.longLongValue;
}

- (void)setHorizontalScrollElasticity:(NSScrollElasticity)elasticity
{
    if (elasticity < NSScrollElasticityAutomatic || elasticity > NSScrollElasticityAllowed)
        return;
    objc_setAssociatedObject(self, &NSScrollViewHorizontalElasticityKey, @(elasticity),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSScrollElasticity)verticalScrollElasticity
{
    NSNumber *value = objc_getAssociatedObject(self, &NSScrollViewVerticalElasticityKey);
    return value == nil ? NSScrollElasticityAutomatic : (NSScrollElasticity)value.longLongValue;
}

- (void)setVerticalScrollElasticity:(NSScrollElasticity)elasticity
{
    if (elasticity < NSScrollElasticityAutomatic || elasticity > NSScrollElasticityAllowed)
        return;
    objc_setAssociatedObject(self, &NSScrollViewVerticalElasticityKey, @(elasticity),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)setScrollerStyle:(NSScrollerStyle)style
{
    if (style != NSScrollerStyleLegacy && style != NSScrollerStyleOverlay)
        return;
    (void)NSScrollViewAdvanceOverlayGeneration(self);
    objc_setAssociatedObject(self, &NSScrollViewScrollerStyleKey, @(style),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSScrollViewOverlayVisibleKey, @NO,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self tile];
    if (style == NSScrollerStyleOverlay) {
        [_vScroller setScrollerStyle:style];
        [_hScroller setScrollerStyle:style];
        [NSScrollViewIndicator(self, YES, NO) pearsSetOverlayAlpha:0.0];
        [NSScrollViewIndicator(self, NO, NO) pearsSetOverlayAlpha:0.0];
        [NSScrollViewIndicator(self, YES, NO) setHidden:YES];
        [NSScrollViewIndicator(self, NO, NO) setHidden:YES];
    } else {
        [_vScroller setScrollerStyle:style];
        [_hScroller setScrollerStyle:style];
        [NSScrollViewIndicator(self, YES, NO) pearsSetOverlayAlpha:1.0];
        [NSScrollViewIndicator(self, NO, NO) pearsSetOverlayAlpha:1.0];
        [NSScrollViewIndicator(self, YES, NO) setHidden:NO];
        [NSScrollViewIndicator(self, NO, NO) setHidden:NO];
    }
}
- (NSBorderType)borderType { return (NSBorderType)_sFlags.borderType; }
- (void)setBorderType:(NSBorderType)borderType
{
    if (borderType > NSGrooveBorder || _sFlags.borderType == borderType)
        return;
    _sFlags.borderType = (unsigned int)borderType;
    [self setNeedsDisplay:YES];
}

- (NSColor *)backgroundColor
{
    // Associated storage keeps the measured Tahoe NSScrollView layout intact.
    return objc_getAssociatedObject(self, &NSScrollViewBackgroundColorKey);
}
- (void)setBackgroundColor:(NSColor *)color
{
    if (self.backgroundColor == color)
        return;
    objc_setAssociatedObject(self, &NSScrollViewBackgroundColorKey, color,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [_contentView setBackgroundColor:color];
    [self setNeedsDisplay:YES];
}
- (BOOL)drawsBackground
{
    NSNumber *value = objc_getAssociatedObject(self,
                                               &NSScrollViewDrawsBackgroundKey);
    return value == nil ? NO : value.boolValue;
}
- (void)setDrawsBackground:(BOOL)drawsBackground
{
    objc_setAssociatedObject(self, &NSScrollViewDrawsBackgroundKey,
                             @(drawsBackground != NO),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [_contentView setDrawsBackground:drawsBackground];
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    if (dirtyRect.size.width <= 0.0 || dirtyRect.size.height <= 0.0)
        return;
    NSRect bounds = self.bounds;
    NSColor *backgroundColor = self.backgroundColor;
    if (self.drawsBackground && backgroundColor != nil) {
        double minX = fmax(NSMinX(bounds), NSMinX(dirtyRect));
        double minY = fmax(NSMinY(bounds), NSMinY(dirtyRect));
        double maxX = fmin(NSMaxX(bounds), NSMaxX(dirtyRect));
        double maxY = fmin(NSMaxY(bounds), NSMaxY(dirtyRect));
        NSRect background = NSMakeRect(minX, minY,
                                       fmax(0.0, maxX - minX),
                                       fmax(0.0, maxY - minY));
        if (background.size.width > 0.0 && background.size.height > 0.0) {
            [backgroundColor setFill];
            NSRectFill(background);
        }
    }
    NSRect border = NSMakeRect(NSMinX(bounds) + 0.5, NSMinY(bounds) + 0.5,
                               fmax(0.0, NSWidth(bounds) - 1.0),
                               fmax(0.0, NSHeight(bounds) - 1.0));
    switch (self.borderType) {
        case NSLineBorder:
            if (border.size.width > 0.0 && border.size.height > 0.0) {
                [[NSColor grayColor] setStroke];
                NSFrameRect(border);
            }
            break;
        case NSBezelBorder:
            if (border.size.width > 2.0 && border.size.height > 2.0) {
                [[NSColor grayColor] setStroke];
                NSFrameRect(NSMakeRect(NSMinX(border) + 1.0, NSMinY(border) + 1.0,
                                       NSWidth(border) - 2.0, NSHeight(border) - 2.0));
            }
            break;
        case NSGrooveBorder:
            if (border.size.width > 0.0 && border.size.height > 0.0) {
                [[NSColor grayColor] setStroke];
                NSFrameRect(border);
                if (border.size.width > 2.0 && border.size.height > 2.0)
                    NSFrameRect(NSMakeRect(NSMinX(border) + 1.0, NSMinY(border) + 1.0,
                                           NSWidth(border) - 2.0,
                                           NSHeight(border) - 2.0));
            }
            break;
        case NSNoBorder:
        default:
            break;
    }
}

- (NSRect)documentVisibleRect
{
    return _contentView.documentVisibleRect;
}

- (NSSize)contentSize
{
    return _contentView.contentSize;
}

- (NSEdgeInsets)contentInset
{
    return self.contentInsets;
}

- (void)setContentInset:(NSEdgeInsets)insets
{
    self.contentInsets = insets;
}

- (BOOL)automaticallyAdjustsContentInsets
{
    return _automaticallyAdjustsContentInsets != 0;
}

- (void)setAutomaticallyAdjustsContentInsets:(BOOL)flag
{
    // TODO: Confirm the full Tahoe automatic-inset calculation and observation
    // behavior; this setter currently triggers a fresh tile pass only.
    _automaticallyAdjustsContentInsets = flag != NO;
    [self tile];
}

- (double)horizontalLineScroll { return _hLineAmt; }
- (void)setHorizontalLineScroll:(double)amount
{
    _hLineAmt = isfinite(amount) ? fmax(0.0, amount) : 0.0;
}
- (double)verticalLineScroll { return _vLineAmt; }
- (void)setVerticalLineScroll:(double)amount
{
    _vLineAmt = isfinite(amount) ? fmax(0.0, amount) : 0.0;
}
- (double)lineScroll
{
    return _vLineAmt;
}
- (void)setLineScroll:(double)amount
{
    self.horizontalLineScroll = amount;
    self.verticalLineScroll = amount;
}
- (double)horizontalPageScroll { return _hPageAmt; }
- (void)setHorizontalPageScroll:(double)amount
{
    _hPageAmt = isfinite(amount) ? fmax(0.0, amount) : 0.0;
}
- (double)verticalPageScroll { return _vPageAmt; }
- (void)setVerticalPageScroll:(double)amount
{
    _vPageAmt = isfinite(amount) ? fmax(0.0, amount) : 0.0;
}
- (double)pageScroll
{
    return _vPageAmt;
}
- (void)setPageScroll:(double)amount
{
    self.horizontalPageScroll = amount;
    self.verticalPageScroll = amount;
}
- (BOOL)scrollsDynamically
{
    return !_sFlags.noDynamicScrolling;
}
- (void)setScrollsDynamically:(BOOL)flag
{
    _sFlags.noDynamicScrolling = flag == NO;
}
- (BOOL)usesPredominantAxisScrolling
{
    return _sFlags.predominantAxisScrolling != 0;
}
- (void)setUsesPredominantAxisScrolling:(BOOL)flag
{
    _sFlags.predominantAxisScrolling = flag != NO;
}

- (NSEdgeInsets)contentInsets
{
    @synchronized (self) {
        return _contentInsets;
    }
}

- (void)setContentInsets:(NSEdgeInsets)insets
{
    if (!isfinite(insets.top) || !isfinite(insets.left) ||
        !isfinite(insets.bottom) || !isfinite(insets.right) ||
        insets.top < 0.0 || insets.left < 0.0 ||
        insets.bottom < 0.0 || insets.right < 0.0)
        return;
    @synchronized (self) {
        if (_contentInsets.top == insets.top &&
            _contentInsets.left == insets.left &&
            _contentInsets.bottom == insets.bottom &&
            _contentInsets.right == insets.right)
            return;
        _contentInsets = insets;
    }
    [self tile];
}

- (void)scrollClipView:(NSClipView *)clipView toPoint:(NSPoint)point
{
    if (clipView != _contentView)
        return;
    [clipView scrollToPoint:point];
    [self reflectScrolledClipView:clipView];
    [NSScrollViewIndicator(self, YES, NO) setNeedsDisplay:YES];
    [NSScrollViewIndicator(self, NO, NO) setNeedsDisplay:YES];
    if (self.scrollerStyle == NSScrollerStyleOverlay)
        [self flashScrollers];
}

- (void)reflectScrolledClipView:(NSClipView *)clipView
{
    if (clipView == nil || clipView != _contentView)
        return;

    NSView *documentView = clipView.documentView;
    if (documentView == nil) {
        [_vScroller setFloatValue:0.0f knobProportion:1.0];
        [_hScroller setFloatValue:0.0f knobProportion:1.0];
        [NSScrollViewIndicator(self, YES, NO) setNeedsDisplay:YES];
        [NSScrollViewIndicator(self, NO, NO) setNeedsDisplay:YES];
        return;
    }

    NSRect visibleRect = [clipView documentVisibleRect];
    NSRect documentBounds = documentView.bounds;
    double visibleWidth = fmax(0.0, NSWidth(visibleRect));
    double visibleHeight = fmax(0.0, NSHeight(visibleRect));
    double documentWidth = fmax(0.0, NSWidth(documentBounds));
    double documentHeight = fmax(0.0, NSHeight(documentBounds));

    // Scroller values are normalized to the document extent; positions outside
    // the document are clamped because clip views may temporarily rubber-band.
    double horizontalRange = fmax(0.0, documentWidth - visibleWidth);
    double verticalRange = fmax(0.0, documentHeight - visibleHeight);
    double horizontalValue = horizontalRange == 0.0 ? 0.0 :
        (visibleRect.origin.x - documentBounds.origin.x) / horizontalRange;
    double verticalValue = verticalRange == 0.0 ? 0.0 :
        (visibleRect.origin.y - documentBounds.origin.y) / verticalRange;
    horizontalValue = fmin(1.0, fmax(0.0, horizontalValue));
    verticalValue = fmin(1.0, fmax(0.0, verticalValue));
    double horizontalProportion = documentWidth <= 0.0 ? 1.0 :
        fmin(1.0, visibleWidth / documentWidth);
    double verticalProportion = documentHeight <= 0.0 ? 1.0 :
        fmin(1.0, visibleHeight / documentHeight);

    if (_vScroller != nil)
        [_vScroller setFloatValue:(float)verticalValue
                   knobProportion:verticalProportion];
    if (_hScroller != nil)
        [_hScroller setFloatValue:(float)horizontalValue
                   knobProportion:horizontalProportion];
    [NSScrollViewIndicator(self, YES, NO) setNeedsDisplay:YES];
    [NSScrollViewIndicator(self, NO, NO) setNeedsDisplay:YES];
}

- (void)_scrollScroller:(id)sender
{
    if (_contentView == nil || ![sender isKindOfClass:[NSScroller class]])
        return;
    BOOL notifyStart = NO;
    @synchronized (self) {
        notifyStart = !_inScrollGesture;
        _inScrollGesture = 1;
        _hasScrollOccurred = 1;
    }
    if (notifyStart)
        [[NSNotificationCenter defaultCenter]
            postNotificationName:NSScrollViewWillStartLiveScrollNotification
                          object:self];
    NSScroller *scroller = sender;
    NSRect visible = _contentView.documentVisibleRect;
    NSRect document = _contentView.documentRect;
    NSPoint origin = _contentView.bounds.origin;
    BOOL vertical = scroller == _vScroller;
    double extent = vertical ? NSHeight(document) : NSWidth(document);
    double viewport = vertical ? NSHeight(visible) : NSWidth(visible);
    double start = vertical ? NSMinY(document) : NSMinX(document);
    double range = fmax(0.0, extent - viewport);
    double value = fmin(1.0, fmax(0.0, scroller.doubleValue));
    NSScrollerPart part = scroller.hitPart;
    double next = vertical ? origin.y : origin.x;
    switch (part) {
    case NSScrollerDecrementLine:
        next -= fmax(1.0, vertical ? _vLineAmt : _hLineAmt);
        break;
    case NSScrollerIncrementLine:
        next += fmax(1.0, vertical ? _vLineAmt : _hLineAmt);
        break;
    case NSScrollerDecrementPage:
        next -= fmax(1.0, viewport * 0.9);
        break;
    case NSScrollerIncrementPage:
        next += fmax(1.0, viewport * 0.9);
        break;
    case NSScrollerKnob:
    default:
        next = start + value * range;
        break;
    }
    if (vertical)
        origin.y = next;
    else
        origin.x = next;
    [self scrollClipView:_contentView toPoint:origin];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSScrollViewDidLiveScrollNotification object:self];
    unsigned long long generation = NSScrollViewAdvanceLiveScrollGeneration(self);
    __weak NSScrollView *weakScrollView = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 NSScrollViewLiveScrollIdleNanoseconds),
                   dispatch_get_main_queue(), ^{
        NSScrollView *scrollView = weakScrollView;
        if (scrollView == nil)
            return;
        BOOL didEnd = NO;
        @synchronized (scrollView) {
            NSNumber *stored = objc_getAssociatedObject(
                scrollView, &NSScrollViewLiveScrollGenerationKey);
            if (scrollView->_inScrollGesture &&
                stored.unsignedLongLongValue == generation) {
                scrollView->_inScrollGesture = 0;
                didEnd = YES;
            }
        }
        if (didEnd) {
            NSScrollViewScheduleElasticitySpring(scrollView);
            [[NSNotificationCenter defaultCenter]
                postNotificationName:NSScrollViewDidEndLiveScrollNotification
                              object:scrollView];
        }
    });
}

- (void)scrollPoint:(NSPoint)point
{
    if (_contentView == nil)
        return;
    [self scrollClipView:_contentView toPoint:point];
}

- (BOOL)scrollRectToVisible:(NSRect)rect
{
    return _contentView != nil && [_contentView scrollRectToVisible:rect];
}

- (BOOL)allowsMagnification
{
    return _allowMagnification != 0;
}

- (void)setAllowsMagnification:(BOOL)allowsMagnification
{
    _allowMagnification = allowsMagnification != NO;
}

- (double)magnification
{
    return _magnification > 0.0 && isfinite(_magnification) ?
        _magnification : 1.0;
}

- (double)minMagnification
{
    return _minMagnification > 0.0 && isfinite(_minMagnification) ?
        _minMagnification : 0.25;
}

- (void)setMinMagnification:(double)magnification
{
    if (!isfinite(magnification) || magnification <= 0.0)
        return;
    _minMagnification = magnification;
    if (_maxMagnification > 0.0 && _maxMagnification < magnification)
        _maxMagnification = magnification;
    if (self.magnification < magnification)
        [self setMagnification:magnification];
}

- (double)maxMagnification
{
    return _maxMagnification > 0.0 && isfinite(_maxMagnification) ?
        _maxMagnification : 4.0;
}

- (void)setMaxMagnification:(double)magnification
{
    if (!isfinite(magnification) || magnification <= 0.0)
        return;
    _maxMagnification = magnification;
    if (_minMagnification > magnification)
        _minMagnification = magnification;
    if (self.magnification > magnification)
        [self setMagnification:magnification];
}

- (void)setMagnification:(double)magnification
{
    NSPoint center = NSMakePoint(NSMidX(_contentView.bounds),
                                 NSMidY(_contentView.bounds));
    [self setMagnification:magnification centeredAtPoint:center];
}

- (void)setMagnification:(double)magnification centeredAtPoint:(NSPoint)point
{
    if (!_allowMagnification || _contentView == nil ||
        _contentView.documentView == nil || !isfinite(magnification) ||
        !isfinite(point.x) || !isfinite(point.y))
        return;
    double oldMagnification = self.magnification;
    double next = fmin(self.maxMagnification,
                       fmax(self.minMagnification, magnification));
    if (fabs(next - oldMagnification) < 0.000001)
        return;

    id<NSScrollViewDelegate> delegate = _delegate;
    if ([delegate respondsToSelector:@selector(scrollView:willMagnifyTo:)])
        [delegate scrollView:self willMagnifyTo:next];
    NSView *documentView = _contentView.documentView;
    NSRect frame = documentView.frame;
    double ratio = next / oldMagnification;
    NSPoint anchorInClip = [_contentView convertPoint:point
                                                fromView:documentView];
    frame.origin.x = anchorInClip.x +
                     (frame.origin.x - anchorInClip.x) * ratio;
    frame.origin.y = anchorInClip.y +
                     (frame.origin.y - anchorInClip.y) * ratio;
    frame.size.width *= ratio;
    frame.size.height *= ratio;
    _magnification = next;
    _effectiveMagnification = next;
    _suppressMagnificationUpdateFromBoundsChange = 1;
    documentView.frame = frame;
    _suppressMagnificationUpdateFromBoundsChange = 0;
    [_contentView setBoundsOrigin:NSMakePoint(
        point.x + (_contentView.bounds.origin.x - point.x) * ratio,
        point.y + (_contentView.bounds.origin.y - point.y) * ratio)];
    [self tile];
    [self reflectScrolledClipView:_contentView];
    if ([delegate respondsToSelector:@selector(scrollView:didMagnifyTo:)])
        [delegate scrollView:self didMagnifyTo:next];
}

- (void)_handleBoundsChangeForSubview:(NSView *)subview
{
    if (subview != _contentView)
        return;
    [self reflectScrolledClipView:_contentView];
    PearsScrollIndicatorView *vertical = NSScrollViewIndicator(self, YES, NO);
    PearsScrollIndicatorView *horizontal = NSScrollViewIndicator(self, NO, NO);
    [vertical setNeedsDisplay:YES];
    [horizontal setNeedsDisplay:YES];
    if (self.scrollerStyle == NSScrollerStyleOverlay)
        [self flashScrollers];
}

- (void)flashScrollers
{
    BOOL overlays = self.scrollerStyle == NSScrollerStyleOverlay;
    BOOL verticalShown = _sFlags.vScrollerStatus != 0;
    BOOL horizontalShown = _sFlags.hScrollerStatus != 0;
    if (!verticalShown && !horizontalShown)
        return;

    if (!overlays) {
        if (verticalShown)
            [_vScroller setHidden:NO];
        if (horizontalShown)
            [_hScroller setHidden:NO];
        return;
    }

    PearsScrollIndicatorView *vertical = NSScrollViewIndicator(self, YES, NO);
    PearsScrollIndicatorView *horizontal = NSScrollViewIndicator(self, NO, NO);
    objc_setAssociatedObject(self, &NSScrollViewOverlayVisibleKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [vertical pearsSetOverlayAlpha:verticalShown ? 1.0 : 0.0];
    [horizontal pearsSetOverlayAlpha:horizontalShown ? 1.0 : 0.0];
    [vertical setHidden:!verticalShown];
    [horizontal setHidden:!horizontalShown];
    unsigned long long generation = NSScrollViewAdvanceOverlayGeneration(self);
    __weak NSScrollView *weakScrollView = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 NSScrollViewOverlayIdleNanoseconds),
                   dispatch_get_main_queue(), ^{
        NSScrollView *scrollView = weakScrollView;
        if (scrollView != nil)
            NSScrollViewFadeOverlay(scrollView, generation, 0);
    });
}

- (void)tile
{
    NSRect bounds = self.bounds;
    if (_contentView == nil) {
        _sFlags.hScrollerStatus = 0;
        _sFlags.vScrollerStatus = 0;
        _sFlags.needsTile = 0;
        return;
    }

    NSSize documentSize = _contentView.contentSize;
    double availableWidth = fmax(0.0, NSWidth(bounds) -
        _contentInsets.left - _contentInsets.right);
    double availableHeight = fmax(0.0, NSHeight(bounds) -
        _contentInsets.top - _contentInsets.bottom);
    double contentOriginX = NSMinX(bounds);
    double contentOriginY = NSMinY(bounds);
    BOOL overlays = self.scrollerStyle == NSScrollerStyleOverlay;
    BOOL showVertical = _sFlags.vScrollerRequired != 0;
    BOOL showHorizontal = _sFlags.hScrollerRequired != 0;
    if (_sFlags.autohidesScrollers) {
        double reservedExtent = overlays ? 0.0 : NSScrollViewIndicatorThickness;
        // Resolve visibility from the unobstructed viewport and only add
        // scrollers. Starting from the requested state can oscillate when
        // removing one bar makes the other axis overflow again.
        showVertical = NO;
        showHorizontal = NO;
        for (NSUInteger pass = 0; pass < 3; pass++) {
            double contentWidth = fmax(0.0, availableWidth -
                (showVertical ? reservedExtent : 0.0));
            double contentHeight = fmax(0.0, availableHeight -
                (showHorizontal ? reservedExtent : 0.0));
            BOOL nextVertical = showVertical ||
                (_sFlags.vScrollerRequired && documentSize.height > contentHeight);
            BOOL nextHorizontal = showHorizontal ||
                (_sFlags.hScrollerRequired && documentSize.width > contentWidth);
            if (nextVertical == showVertical && nextHorizontal == showHorizontal)
                break;
            showVertical = nextVertical;
            showHorizontal = nextHorizontal;
        }
    }

    BOOL rulersVisible = _sFlags.showRulers != 0;
    double horizontalRulerHeight = rulersVisible && _sFlags.hasHorizontalRuler &&
        _horizontalRuler != nil ? _horizontalRuler.requiredThickness : 0.0;
    double verticalRulerWidth = rulersVisible && _sFlags.hasVerticalRuler &&
        _verticalRuler != nil ? _verticalRuler.requiredThickness : 0.0;
    if (!isfinite(horizontalRulerHeight) || horizontalRulerHeight < 0.0)
        horizontalRulerHeight = 0.0;
    if (!isfinite(verticalRulerWidth) || verticalRulerWidth < 0.0)
        verticalRulerWidth = 0.0;
    double contentWidth = fmax(0.0, NSWidth(bounds) - verticalRulerWidth -
        (!overlays && showVertical ? NSScrollViewIndicatorThickness : 0.0));
    double contentHeight = fmax(0.0, NSHeight(bounds) - horizontalRulerHeight -
        (!overlays && showHorizontal ? NSScrollViewIndicatorThickness : 0.0));
    _sFlags.hScrollerStatus = showHorizontal;
    _sFlags.vScrollerStatus = showVertical;
    _sFlags.needsTile = 0;
    // Insets are represented by the clip view's visible rect; applying them
    // to the clip frame as well would reduce the document viewport twice.
    [_contentView setFrame:NSMakeRect(contentOriginX + verticalRulerWidth,
                                      NSMinY(bounds) + horizontalRulerHeight,
                                      contentWidth, contentHeight)];
    [_contentView setContentInsets:_contentInsets];
    if (_horizontalRuler != nil)
        _horizontalRuler.clientView = _contentView.documentView;
    if (_verticalRuler != nil)
        _verticalRuler.clientView = _contentView.documentView;
    if (rulersVisible && _horizontalRuler != nil) {
        [_horizontalRuler setFrame:NSMakeRect(contentOriginX + verticalRulerWidth,
            contentOriginY + NSHeight(bounds) - horizontalRulerHeight,
            fmax(0.0, NSWidth(bounds) - verticalRulerWidth), horizontalRulerHeight)];
        [_horizontalRuler setHidden:!_sFlags.hasHorizontalRuler];
    } else {
        [_horizontalRuler setHidden:YES];
    }
    if (rulersVisible && _verticalRuler != nil) {
        [_verticalRuler setFrame:NSMakeRect(contentOriginX, contentOriginY,
            verticalRulerWidth, fmax(0.0, NSHeight(bounds) - horizontalRulerHeight))];
        [_verticalRuler setHidden:!_sFlags.hasVerticalRuler];
    } else {
        [_verticalRuler setHidden:YES];
    }

    if (_vScroller != nil && showVertical) {
        [_vScroller setFrame:NSMakeRect(contentOriginX + NSWidth(bounds) -
            NSScrollViewIndicatorThickness,
            contentOriginY + horizontalRulerHeight + (!overlays && showHorizontal ?
                              NSScrollViewIndicatorThickness : 0.0),
            overlays ? 8.0 : NSScrollViewIndicatorThickness,
            overlays ? NSHeight(bounds) - horizontalRulerHeight : contentHeight)];
        [_vScroller setHidden:NO];
    } else {
        [_vScroller setHidden:YES];
    }
    if (_hScroller != nil && showHorizontal) {
        [_hScroller setFrame:NSMakeRect(contentOriginX,
            contentOriginY + horizontalRulerHeight,
            overlays ? NSWidth(bounds) - verticalRulerWidth : contentWidth,
            overlays ? 8.0 : NSScrollViewIndicatorThickness)];
        [_hScroller setHidden:NO];
    } else {
        [_hScroller setHidden:YES];
    }

    PearsScrollIndicatorView *vertical = NSScrollViewIndicator(self, YES,
                                                                showVertical);
    if (showVertical) {
        double indicatorWidth = overlays ? 8.0 : NSScrollViewIndicatorThickness;
        double indicatorHeight = overlays ? NSHeight(bounds) - horizontalRulerHeight : contentHeight;
        [vertical setFrame:NSMakeRect(contentOriginX + NSWidth(bounds) -
            indicatorWidth,
            contentOriginY + horizontalRulerHeight +
                (!overlays && showHorizontal ? NSScrollViewIndicatorThickness : 0.0),
            indicatorWidth, indicatorHeight)];
        if (vertical.superview != self)
            [self addSubview:vertical];
        if (!overlays)
            [vertical setHidden:NO];
        [vertical setNeedsDisplay:YES];
    } else {
        [vertical removeFromSuperview];
    }

    PearsScrollIndicatorView *horizontal = NSScrollViewIndicator(self, NO,
                                                                  showHorizontal);
    if (showHorizontal) {
        double indicatorHeight = overlays ? 8.0 : NSScrollViewIndicatorThickness;
        [horizontal setFrame:NSMakeRect(contentOriginX,
            contentOriginY + horizontalRulerHeight,
            overlays ? NSWidth(bounds) - verticalRulerWidth : contentWidth,
            indicatorHeight)];
        if (horizontal.superview != self)
            [self addSubview:horizontal];
        if (!overlays)
            [horizontal setHidden:NO];
        [horizontal setNeedsDisplay:YES];
    } else {
        [horizontal removeFromSuperview];
    }
    if (overlays) {
        BOOL overlayVisible = [objc_getAssociatedObject(
            self, &NSScrollViewOverlayVisibleKey) boolValue];
        if (!overlayVisible) {
            [vertical pearsSetOverlayAlpha:0.0];
            [horizontal pearsSetOverlayAlpha:0.0];
        }
        if (!showVertical)
            [vertical setHidden:YES];
        else
            [vertical setHidden:!overlayVisible];
        if (!showHorizontal)
            [horizontal setHidden:YES];
        else
            [horizontal setHidden:!overlayVisible];
    }
    [self setNeedsDisplay:YES];
}

- (void)scrollWheel:(NSEvent *)event
{
    if (event == nil || event.type != NSEventTypeScrollWheel || _contentView == nil)
        return;
    NSPoint origin = _contentView.bounds.origin;
    double deltaX = event.scrollingDeltaX;
    double deltaY = event.scrollingDeltaY;
    if (!isfinite(deltaX) || !isfinite(deltaY) ||
        !isfinite(origin.x + deltaX) || !isfinite(origin.y + deltaY))
        return;

    if (_sFlags.autoforwardsScrollWheelEvents) {
        NSRect visibleRect = _contentView.documentVisibleRect;
        NSRect documentBounds = _contentView.documentView.bounds;
        BOOL cannotScrollX = NSWidth(documentBounds) <= NSWidth(visibleRect) ||
            (deltaX < 0.0 && visibleRect.origin.x <= NSMinX(documentBounds)) ||
            (deltaX > 0.0 && NSMaxX(visibleRect) >= NSMaxX(documentBounds));
        BOOL cannotScrollY = NSHeight(documentBounds) <= NSHeight(visibleRect) ||
            (deltaY < 0.0 && visibleRect.origin.y <= NSMinY(documentBounds)) ||
            (deltaY > 0.0 && NSMaxY(visibleRect) >= NSMaxY(documentBounds));
        BOOL cannotScrollRequestedAxes =
            (deltaX == 0.0 || cannotScrollX) &&
            (deltaY == 0.0 || cannotScrollY);
        if (cannotScrollRequestedAxes && self.nextResponder != nil) {
            [self.nextResponder scrollWheel:event];
            return;
        }
    }

    BOOL continuous = event.hasPreciseScrollingDeltas != 0;
    NSEventPhase phase = event.phase;
    NSEventPhase momentumPhase = event.momentumPhase;
    BOOL hasExplicitPhase = phase != NSEventPhaseNone || momentumPhase != NSEventPhaseNone;
    BOOL phaseEndsGesture = (phase & (NSEventPhaseEnded | NSEventPhaseCancelled)) != 0 &&
                            momentumPhase == NSEventPhaseNone;
    BOOL momentumEndsGesture =
        (momentumPhase & (NSEventPhaseEnded | NSEventPhaseCancelled)) != 0;
    BOOL phaseIsActive = ((phase | momentumPhase) &
                          (NSEventPhaseBegan | NSEventPhaseChanged)) != 0;
    BOOL startsGesture = phaseIsActive || (continuous && !hasExplicitPhase);
    BOOL notifyStart = NO;
    if (continuous || hasExplicitPhase) {
        @synchronized (self) {
            notifyStart = !_inScrollGesture && startsGesture;
            if (startsGesture)
                _inScrollGesture = 1;
            _hasScrollOccurred = 1;
        }
        if (phaseEndsGesture || momentumEndsGesture) {
            NSScrollViewAdvanceLiveScrollGeneration(self);
        } else if (_inScrollGesture) {
            unsigned long long generation = NSScrollViewAdvanceLiveScrollGeneration(self);
            __weak NSScrollView *weakScrollView = self;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                         NSScrollViewLiveScrollIdleNanoseconds),
                           dispatch_get_main_queue(), ^{
                NSScrollView *scrollView = weakScrollView;
                if (scrollView == nil)
                    return;
                BOOL didEnd = NO;
                @synchronized (scrollView) {
                    NSNumber *stored = objc_getAssociatedObject(
                        scrollView, &NSScrollViewLiveScrollGenerationKey);
                    if (scrollView->_inScrollGesture &&
                        stored.unsignedLongLongValue == generation) {
                        scrollView->_inScrollGesture = 0;
                        didEnd = YES;
                    }
                }
                if (didEnd) {
                    NSScrollViewScheduleElasticitySpring(scrollView);
                    [[NSNotificationCenter defaultCenter]
                        postNotificationName:NSScrollViewDidEndLiveScrollNotification
                                      object:scrollView];
                }
            });
        }
        if (notifyStart) {
            [[NSNotificationCenter defaultCenter]
                postNotificationName:NSScrollViewWillStartLiveScrollNotification object:self];
        }
    }
    NSPoint destination = NSMakePoint(origin.x + deltaX, origin.y + deltaY);
    NSRect document = [_contentView documentRect];
    NSRect viewport = _contentView.bounds;
    NSEdgeInsets insets = _contentView.contentInsets;
    double minX = NSMinX(document) - fmax(0.0, insets.left);
    double minY = NSMinY(document) - fmax(0.0, insets.bottom);
    double maxX = fmax(minX, NSMaxX(document) - NSWidth(viewport) +
                              fmax(0.0, insets.right));
    double maxY = fmax(minY, NSMaxY(document) - NSHeight(viewport) +
                              fmax(0.0, insets.top));
    NSScrollElasticity horizontal = self.horizontalScrollElasticity;
    NSScrollElasticity vertical = self.verticalScrollElasticity;
    if (horizontal == NSScrollElasticityAutomatic)
        horizontal = NSScrollElasticityAllowed;
    if (vertical == NSScrollElasticityAutomatic)
        vertical = NSScrollElasticityAllowed;
    if (horizontal == NSScrollElasticityAllowed) {
        if (destination.x < minX || destination.x > maxX) {
            double edge = destination.x < minX ? minX : maxX;
            destination.x = edge + (destination.x - edge) * 0.35;
        }
    }
    if (vertical == NSScrollElasticityAllowed) {
        if (destination.y < minY || destination.y > maxY) {
            double edge = destination.y < minY ? minY : maxY;
            destination.y = edge + (destination.y - edge) * 0.35;
        }
    }
    [_contentView _setDontConstrainScroll:YES];
    [self scrollClipView:_contentView toPoint:destination];
    [_contentView _setDontConstrainScroll:NO];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSScrollViewDidLiveScrollNotification object:self];
    if (phaseEndsGesture || momentumEndsGesture) {
        NSScrollViewScheduleElasticitySpring(self);
        BOOL didEnd = NO;
        @synchronized (self) {
            if (_inScrollGesture) {
                _inScrollGesture = 0;
                didEnd = YES;
            }
        }
        if (didEnd) {
            [[NSNotificationCenter defaultCenter]
                postNotificationName:NSScrollViewDidEndLiveScrollNotification object:self];
        }
    }
}

- (void)keyDown:(NSEvent *)event
{
    if (event == nil || event.type != NSEventTypeKeyDown ||
        _contentView == nil) {
        [super keyDown:event];
        return;
    }

    NSRect bounds = _contentView.bounds;
    NSPoint destination = bounds.origin;
    NSRect documentRect = _contentView.documentRect;
    NSEdgeInsets insets = _contentView.contentInsets;
    double horizontalStep = fmax(1.0, bounds.size.width / 10.0);
    double verticalStep = fmax(1.0, bounds.size.height / 10.0);
    switch (event.keyCode) {
        case 123: destination.x -= horizontalStep; break; // Left
        case 124: destination.x += horizontalStep; break; // Right
        case 125: destination.y += verticalStep; break;   // Down
        case 126: destination.y -= verticalStep; break;   // Up
        case 116: destination.y -= bounds.size.height; break; // Page Up
        case 121: destination.y += bounds.size.height; break; // Page Down
        case 115:
            destination.y = NSMinY(documentRect) - insets.bottom;
            break;
        case 119:
            destination.y = fmax(NSMinY(documentRect) - insets.bottom,
                NSMaxY(documentRect) - bounds.size.height + insets.top);
            break;
        default:
            [super keyDown:event];
            return;
    }
    [self scrollClipView:_contentView toPoint:destination];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self tile];
}

@end
