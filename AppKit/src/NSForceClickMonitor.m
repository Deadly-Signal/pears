// SPDX-License-Identifier: MIT
#import <AppKit/NSForceClickMonitor.h>
#include <math.h>

@implementation NSForceClickMonitor
+ (signed char)_forceClickPossibleFromEvent:(NSEvent *)event respectUserPreferences:(signed char)preferences
{
    return event != nil && event.type == NSEventTypePressure &&
        (!preferences || [self forceClickUserPreferencesEnabled]);
}
+ (void)_lookupStyleSettingDidChangeNotification:(id)notification
{
    (void)notification;
    // Preference refresh is intentionally a no-op until a preference service
    // is present; event-local force-click state remains usable.
}
+ (signed char)forceClickUserPreferencesEnabled { return 1; }
- (instancetype)init { return [self initWithEvent:nil]; }
- (instancetype)initWithEvent:(NSEvent *)event
{
    return [self _initWithEvent:event ignoreForceClickSystemPreferences:0];
}
- (instancetype)_initWithEvent:(NSEvent *)event ignoreForceClickSystemPreferences:(signed char)ignore
{
    self = [super init];
    if (self != nil) {
        _allowableMovement = 10.0;
        _maxProgress = 1.0;
        if (event != nil && ![[self class] _forceClickPossibleFromEvent:event respectUserPreferences:!ignore]) {
            return nil;
        }
        [self firstMouseEvent:event];
    }
    return self;
}
- (long long)state { return _state; }
- (void)setState:(long long)value { _state = value; }
- (double)progress { return _progress; }
- (void)setProgress:(double)value
{
    if (!isfinite(value)) value = 0.0;
    _progress = fmax(0.0, fmin(value, _maxProgress));
}
- (double)allowableMovement { return _allowableMovement; }
- (void)setAllowableMovement:(double)value { _allowableMovement = isfinite(value) && value > 0.0 ? value : 0.0; }
- (id)target { return _target; }
- (void)setTarget:(id)value { _target = value; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)value { _action = value; }
- (NSPoint)location { return _location; }
- (void)firstMouseEvent:(NSEvent *)event
{
    if (event == nil) return;
    _startEvent = event;
    _startLocation = _location = event.locationInWindow;
    _flags._firstEventProcessed = 1;
    _state = 1;
}
- (void)sendEvent:(NSEvent *)event
{
    if (event == nil) return;
    switch (event.type) {
        case NSEventTypeLeftMouseDown: [self mouseDown:event]; break;
        case NSEventTypeLeftMouseDragged: [self mouseDragged:event]; break;
        case NSEventTypeLeftMouseUp: [self mouseUp:event]; break;
        case NSEventTypePressure: [self pressureChangeWithEvent:event]; break;
        default: break;
    }
}
- (void)cancel { _state = 0; _progress = 0.0; }
- (void)mouseDown:(NSEvent *)event { [self firstMouseEvent:event]; }
- (void)mouseDragged:(NSEvent *)event
{
    _location = event.locationInWindow;
    double dx = _location.x - _startLocation.x, dy = _location.y - _startLocation.y;
    if (dx * dx + dy * dy > _allowableMovement * _allowableMovement) [self cancel];
}
- (void)mouseUp:(NSEvent *)event { (void)event; if (_state != 2) [self cancel]; }
- (void)pressureChangeWithEvent:(NSEvent *)event
{
    _location = event.locationInWindow;
    [self setProgress:event.pressure];
    if (_progress >= _maxProgress) {
        _state = 2;
        if (_target != nil && _action != NULL && [_target respondsToSelector:_action]) {
            void (*invoke)(id, SEL, id) = (void *)[_target methodForSelector:_action];
            invoke(_target, _action, self);
        }
    }
}
@end
