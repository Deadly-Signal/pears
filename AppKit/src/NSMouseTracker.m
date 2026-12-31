// SPDX-License-Identifier: MIT
#import <AppKit/NSMouseTracker.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSView.h>
#import <Foundation/NSDate.h>
#import <objc/runtime.h>
#include <math.h>

@implementation NSMouseTracker
- (instancetype)init { return [super init]; }
- (id)delegate { return _delegate; }
- (void)_setDelegate:(id)value { _delegate = value; }
- (NSView *)view { return _view; }
- (double)delay { return _delay; }
- (double)interval { return _interval; }
- (NSPoint)initialPoint { return _initialPoint; }
- (NSPoint)previousPoint { return _previousPoint; }
- (NSPoint)currentPoint { return _currentPoint; }
- (NSEvent *)initialEvent { return _initialEvent; }
- (NSEvent *)previousEvent { return _previousEvent; }
- (long long)eventMask { return _eventMask; }
- (void)setEventMask:(long long)value { _eventMask = (int)value; }
- (void)setPeriodicDelay:(double)delay interval:(double)interval
{
    _delay = isfinite(delay) && delay > 0.0 ? delay : 0.0;
    _interval = isfinite(interval) && interval > 0.0 ? interval : 0.0;
}
- (unsigned long long)trackingConstraint { return _trackingConstraint; }
- (void)setTrackingConstraint:(unsigned long long)value { _trackingConstraint = value; }
- (unsigned long long)trackingConstraintKeyMask { return _trackingConstraintKeyMask; }
- (void)setTrackingConstraintKeyMask:(unsigned long long)value { _trackingConstraintKeyMask = (unsigned int)value; }
- (NSPoint)_getLocalPoint:(NSPoint)point
{
    if (_view != nil && [_view respondsToSelector:@selector(convertPoint:fromView:)])
        return [_view convertPoint:point fromView:nil];
    return point;
}
- (NSPoint)_constrainPoint:(NSPoint)point withEvent:(NSEvent *)event
{
    SEL selector = @selector(mouseTracker:constrainPoint:withEvent:);
    if ([_delegate respondsToSelector:selector]) {
        NSPoint (*invoke)(id, SEL, id, NSPoint, id) = (void *)[_delegate methodForSelector:selector];
        return invoke(_delegate, selector, self, point, event);
    }
    return point;
}
- (NSEvent *)nextEventForWindow:(id)window
{
    NSApplication *application = NSApp;
    if (application == nil) return nil;

    NSEventMask mask = _eventMask != 0 ? (NSEventMask)(unsigned int)_eventMask : NSEventMaskAny;
    NSEvent *event = [application nextEventMatchingMask:mask
        untilDate:[NSDate date] inMode:@"NSDefaultRunLoopMode" dequeue:NO];
    if (event == nil || (window != nil && event.window != window)) return nil;

    // Peek first so events for other windows remain in the shared application queue.
    NSEvent *dequeued = [application nextEventMatchingMask:mask untilDate:[NSDate date]
        inMode:@"NSDefaultRunLoopMode" dequeue:YES];
    if (dequeued != nil && window != nil && dequeued.window != window) {
        [application postEvent:dequeued atStart:YES];
        return nil;
    }
    return dequeued;
}
- (signed char)startTrackingWithEvent:(NSEvent *)event inView:(NSView *)view withDelegate:(id)delegate
{
    if (event == nil) return 0;
    _view = view;
    [self _setDelegate:delegate];
    _initialEvent = event;
    _previousEvent = nil;
    _currentEvent = event;
    _initialPoint = _previousPoint = _currentPoint = [self _getLocalPoint:event.locationInWindow];
    SEL selector = @selector(mouseTracker:startTrackingWithEvent:inView:);
    if ([delegate respondsToSelector:selector]) {
        signed char (*invoke)(id, SEL, id, id, id) = (void *)[delegate methodForSelector:selector];
        return invoke(delegate, selector, self, event, view);
    }
    return 1;
}
- (signed char)continueTrackingWithEvent:(NSEvent *)event
{
    if (event == nil) return 0;
    _previousEvent = _currentEvent;
    _currentEvent = event;
    _previousPoint = _currentPoint;
    _currentPoint = [self _constrainPoint:[self _getLocalPoint:event.locationInWindow] withEvent:event];
    SEL selector = @selector(mouseTracker:continueTrackingWithEvent:);
    if ([_delegate respondsToSelector:selector]) {
        signed char (*invoke)(id, SEL, id, id) = (void *)[_delegate methodForSelector:selector];
        return invoke(_delegate, selector, self, event);
    }
    return 1;
}
- (signed char)stopTrackingWithEvent:(NSEvent *)event
{
    SEL selector = @selector(mouseTracker:stopTrackingWithEvent:);
    signed char result = 1;
    if ([_delegate respondsToSelector:selector]) {
        signed char (*invoke)(id, SEL, id, id) = (void *)[_delegate methodForSelector:selector];
        result = invoke(_delegate, selector, self, event);
    }
    [self _releaseEvents];
    _view = nil;
    _delegate = nil;
    return result;
}
- (signed char)trackWithEvent:(NSEvent *)event inView:(NSView *)view withDelegate:(id)delegate
{
    if (![self startTrackingWithEvent:event inView:view withDelegate:delegate]) return 0;
    return [self continueTrackingWithEvent:event];
}
- (void)_releaseEvents
{
    _initialEvent = nil;
    _previousEvent = nil;
    _currentEvent = nil;
}
@end
