// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>
#import <math.h>
#import <dispatch/dispatch.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char NSScrollViewLiveScrollGenerationKey;
static const int64_t NSScrollViewLiveScrollIdleNanoseconds = 150 * NSEC_PER_MSEC;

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
    [self setNeedsDisplay:YES];
}

- (NSView *)documentView { return _contentView.documentView; }
- (void)setDocumentView:(NSView *)documentView
{
    [_contentView setDocumentView:documentView];
    [self setNeedsDisplay:YES];
}
- (BOOL)hasVerticalScroller { return _sFlags.vScrollerRequired; }
- (void)setHasVerticalScroller:(BOOL)flag { _sFlags.vScrollerRequired = flag != NO; }
- (BOOL)hasHorizontalScroller { return _sFlags.hScrollerRequired; }
- (void)setHasHorizontalScroller:(BOOL)flag { _sFlags.hScrollerRequired = flag != NO; }
- (BOOL)autohidesScrollers { return _sFlags.autohidesScrollers; }
- (void)setAutohidesScrollers:(BOOL)flag { _sFlags.autohidesScrollers = flag != NO; }
- (NSBorderType)borderType { return (NSBorderType)_sFlags.borderType; }
- (void)setBorderType:(NSBorderType)borderType
{
    if (borderType <= NSGrooveBorder)
        _sFlags.borderType = (unsigned int)borderType;
}

- (NSRect)documentVisibleRect
{
    return _contentView.documentVisibleRect;
}

- (void)scrollClipView:(NSClipView *)clipView toPoint:(NSPoint)point
{
    if (clipView != _contentView)
        return;
    [clipView scrollToPoint:point];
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
        } else if (startsGesture) {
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
    [self scrollClipView:_contentView
                 toPoint:NSMakePoint(origin.x + deltaX, origin.y + deltaY)];
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSScrollViewDidLiveScrollNotification object:self];
    if (phaseEndsGesture || momentumEndsGesture) {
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

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    if (_contentView != nil)
        _contentView.frame = self.bounds;
}

@end
