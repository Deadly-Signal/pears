// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#include <math.h>

@implementation NSAnimation

- (instancetype)init
{
    return [self initWithDuration:1.0 animationCurve:NSAnimationEaseInOut];
}

- (instancetype)initWithDuration:(double)duration animationCurve:(NSAnimationCurve)curve
{
    if ((self = [super init])) {
        _duration = isfinite(duration) && duration > 0.0 ? duration : 1.0;
        _framesPerSecond = 60.0f;
        self.animationCurve = curve;
    }
    return self;
}

- (double)duration { return _duration; }
- (void)setDuration:(double)value
{
    if (isfinite(value) && value > 0.0) _duration = value;
}
- (float)frameRate { return _framesPerSecond; }
- (void)setFrameRate:(float)value
{
    if (isfinite(value) && value > 0.0f) _framesPerSecond = value;
}
- (NSAnimationCurve)animationCurve { return (NSAnimationCurve)_aFlags.animationCurve; }
- (void)setAnimationCurve:(NSAnimationCurve)value
{
    if (value <= NSAnimationLinear) _aFlags.animationCurve = (unsigned int)value;
}
- (float)currentProgress { return _currentProgress; }
- (void)setCurrentProgress:(float)value
{
    if (!isfinite(value)) return;
    _currentProgress = fminf(1.0f, fmaxf(0.0f, value));
    if (_currentProgress >= 1.0f) _aFlags.animating = 0;
}
- (float)currentValue
{
    float p = _currentProgress;
    switch (self.animationCurve) {
        case NSAnimationEaseInOut:
            return p < 0.5f ? 2.0f * p * p : 1.0f - 2.0f * (1.0f - p) * (1.0f - p);
        case NSAnimationEaseIn: return p * p;
        case NSAnimationEaseOut: return 1.0f - (1.0f - p) * (1.0f - p);
        case NSAnimationLinear: return p;
    }
    return p;
}
- (signed char)isAnimating { return _aFlags.animating ? 1 : 0; }
- (void)startAnimation
{
    // TODO: Integrate a run-loop/display-link scheduler and delegate callbacks.
    _currentProgress = 0.0f;
    _aFlags.animating = 1;
}
- (void)stopAnimation { _aFlags.animating = 0; }

@end
