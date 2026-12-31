// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollingMomentumCalculator.h>
#import <math.h>

@implementation _NSScrollingMomentumCalculator
- (instancetype)init {
    if ((self = [super init])) {
        _decelerationRate = 0.998;
        _horizontalScrollDecelerationFactor = 1.0;
        _verticalScrollDecelerationFactor = 1.0;
    }
    return self;
}
- (double)durationUntilStop {
    double speed = hypot(_initialVelocity.x, _initialVelocity.y);
    return speed <= 0.01 ? 0.0 : log(0.01 / speed) / log(_decelerationRate);
}
- (CGPoint)velocityVectorAfterDuration:(double)duration {
    double time = fmax(0.0, duration);
    double decay = pow(_decelerationRate, time);
    return CGPointMake(_initialVelocity.x * decay * _horizontalScrollDecelerationFactor,
                       _initialVelocity.y * decay * _verticalScrollDecelerationFactor);
}
- (double)velocityAfterDuration:(double)duration {
    CGPoint velocity = [self velocityVectorAfterDuration:duration];
    return hypot(velocity.x, velocity.y);
}
- (CGPoint)positionAfterDuration:(double)duration {
    double time = fmax(0.0, duration);
    double decay = pow(_decelerationRate, time);
    double divisor = log(_decelerationRate);
    if (fabs(divisor) < 1e-12) return _initialOrigin;
    return CGPointMake(_initialOrigin.x + _initialVelocity.x * (decay - 1.0) / divisor,
                       _initialOrigin.y + _initialVelocity.y * (decay - 1.0) / divisor);
}
- (void)calculateDestination {
    _destinationOrigin = [self positionAfterDuration:self.durationUntilStop];
}
- (void)calculateToReachDestination {
    _initialOrigin = _destinationOrigin;
    _initialVelocity = CGPointZero;
}
@end
