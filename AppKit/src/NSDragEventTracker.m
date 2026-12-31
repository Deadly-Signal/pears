// SPDX-License-Identifier: MIT
#import <AppKit/NSEventTracker.h>
#import <AppKit/NSView.h>
#include <math.h>

@implementation NSDragEventTracker
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _movementThreshold = 3.0;
        _timeoutThreshold = 0.5;
    }
    return self;
}
- (NSPoint)location { return _location; }
- (void)setLocation:(NSPoint)value { _location = value; }
- (double)gestureAmount { return _gestureAmount; }
- (void)setGestureAmount:(double)value
{
    _gestureAmount = isfinite(value) ? value : 0.0;
}
- (long long)stage { return _stage; }
- (void)setStage:(long long)value { _stage = value; }
- (signed char)wantsRightMouseEvents { return _wantsRightMouseEvents; }
- (void)setWantsRightMouseEvents:(signed char)value { _wantsRightMouseEvents = value != 0; }
- (signed char)routesScrollWheelEventsToWindow { return _routesScrollWheelEventsToWindow; }
- (void)setRoutesScrollWheelEventsToWindow:(signed char)value { _routesScrollWheelEventsToWindow = value != 0; }
- (unsigned long long)discardEventMask { return _discardEventMask; }
- (void)setDiscardEventMask:(unsigned long long)value { _discardEventMask = value; }
- (double)movementThreshold { return _movementThreshold; }
- (void)setMovementThreshold:(double)value
{
    _movementThreshold = isfinite(value) && value > 0.0 ? value : 0.0;
}
- (double)timeoutThreshold { return _timeoutThreshold; }
- (void)setTimeoutThreshold:(double)value
{
    _timeoutThreshold = isfinite(value) && value > 0.0 ? value : 0.0;
}
- (NSPoint)locationInView:(id)view
{
    if (view != nil && [view respondsToSelector:@selector(convertPoint:fromView:)])
        return [view convertPoint:_location fromView:nil];
    return _location;
}
- (void)trackEvent:(NSEvent *)event usingHandler:(void (^)(NSEvent *))handler
{
    if (event != nil) {
        NSPoint location = event.locationInWindow;
        if (isfinite(location.x) && isfinite(location.y))
            _location = location;
    }
    [super trackEvent:event usingHandler:handler];
}
@end
