// SPDX-License-Identifier: MIT
#import <AppKit/NSMoveHelper.h>
#import <Foundation/NSDate.h>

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
    if (step < 0.0) step = 0.0;
    _elapsedTime += step;
    _remainingTime = _totalTime - _elapsedTime;
    if (_remainingTime <= 0.0) [self cleanUpAnimation];
}
- (void)interruptRunningAnimationIfNeeded { if (!_done) [self cleanUpAnimation]; }
// TODO: Drive window motion from a display link when the animation backend is available.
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
