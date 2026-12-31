// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSScreen;
@interface NSMoveHelper : NSObject {
@private
    double _startTime;
    double _totalTime;
    double _elapsedTime;
    double _remainingTime;
    signed char _done;
    long long _animationSerial;
    id _displayLink;
    unsigned long long _signpostID;
}
- (instancetype)init;
- (BOOL)isAnimating;
- (double)animationDuration;
- (void)animateStep:(double)step;
- (void)interruptRunningAnimationIfNeeded;
- (BOOL)shouldSkipAnimation;
- (NSScreen *)screen;
- (id)runLoopMode;
- (void)setUpAnimation;
- (void)cleanUpAnimation;
@end
