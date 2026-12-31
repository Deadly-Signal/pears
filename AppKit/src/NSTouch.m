// SPDX-License-Identifier: MIT
#import <AppKit/NSTouch.h>
#import <AppKit/NSTouchDevice.h>
#import <AppKit/NSView.h>
#import <Foundation/NSString.h>

@implementation NSTouch
- (instancetype)init {
    return [self initWithIdentity:nil phase:0 normalizedPosition:NSZeroPoint
                             type:NSTouchTypeDirect device:nil];
}

- (instancetype)initWithIdentity:(id)identity phase:(NSTouchPhase)phase
               normalizedPosition:(NSPoint)position type:(NSTouchType)type
                         device:(NSTouchDevice *)device
{
    if ((self = [super init])) {
        _identity = identity;
        _phase = phase;
        _pos1 = position;
        _pos0 = position;
        _touchType = type;
        _device = device;
        _deviceSize = device.surfaceSize;
        _index = 0;
    }
    return self;
}

- (id)identity { return _identity; }
- (NSTouchPhase)phase { return (NSTouchPhase)_phase; }
- (NSPoint)normalizedPosition {
    if (!_flags._locIsPixels || _deviceSize.width == 0.0 || _deviceSize.height == 0.0)
        return _pos1;
    return NSMakePoint(_pos1.x / _deviceSize.width, _pos1.y / _deviceSize.height);
}
- (NSPoint)previousNormalizedPosition {
    if (!_flags._locIsPixels || _deviceSize.width == 0.0 || _deviceSize.height == 0.0)
        return _pos0;
    return NSMakePoint(_pos0.x / _deviceSize.width, _pos0.y / _deviceSize.height);
}
- (NSSize)deviceSize { return _deviceSize; }
- (double)timestamp { return _timestamp; }
- (signed char)isResting { return (signed char)_flags._resting; }
- (NSTouchDevice *)device { return _device; }
- (NSTouchType)type { return (NSTouchType)_touchType; }
- (double)magnitude { return _force; }
- (signed char)isPrimary { return (signed char)(_index == 0); }

- (NSPoint)locationInView:(NSView *)view {
    NSPoint point = [self normalizedPosition];
    if (view == nil)
        return point;
    if (_view == nil) return point;
    return [view convertPoint:point fromView:_view];
}

- (NSPoint)previousLocationInView:(NSView *)view
{
    NSPoint point = [self previousNormalizedPosition];
    if (view == nil || _view == nil)
        return point;
    return [view convertPoint:point fromView:_view];
}

- (id)copyWithZone:(NSZone *)zone {
    (void)zone;
    return self;
}

- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: %p; identity=%@ phase=%llu position={%.4f, %.4f}>",
        NSStringFromClass(self.class), self, _identity, _phase,
        [self normalizedPosition].x, [self normalizedPosition].y];
}
@end
