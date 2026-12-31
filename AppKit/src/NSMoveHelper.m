// SPDX-License-Identifier: MIT
#import <AppKit/NSMoveHelper.h>
#import <Foundation/NSDate.h>
#include <math.h>

@implementation NSMoveHelper
- (instancetype)init
{
    if ((self = [super init])) _done = 1;
    return self;
}
- (BOOL)isAnimating { return !_done; }
- (double)animationDuration { return _totalTime; }
- (void)animateStep:(double)step
{
    if (_done) return;
    if (!isfinite(step) || step < 0.0) step = 0.0;
    _elapsedTime += step;
    if (!isfinite(_totalTime) || _totalTime <= 0.0 ||
        _elapsedTime >= _totalTime) {
        [self cleanUpAnimation];
        return;
    }
    _remainingTime = _totalTime - _elapsedTime;
}
- (void)interruptRunningAnimationIfNeeded { if (!_done) [self cleanUpAnimation]; }
// TODO: Drive window motion from a display link when an animation backend and
// target-window contract are available; duration tracking remains deterministic.
- (BOOL)shouldSkipAnimation { return YES; }
- (id)runLoopMode { return @"NSRunLoopCommonModes"; }
- (NSScreen *)screen { return nil; }
- (void)setUpAnimation
{
    _startTime = NSDate.timeIntervalSinceReferenceDate;
    _elapsedTime = 0.0;
    _remainingTime = _totalTime;
    _done = 0;
}
- (void)cleanUpAnimation
{
    _done = 1;
    _remainingTime = 0.0;
    _displayLink = nil;
}
@end
