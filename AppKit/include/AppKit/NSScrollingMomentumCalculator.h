// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
#import <CoreGraphics/CGGeometry.h>

@interface _NSScrollingMomentumCalculator : NSObject {
@private
    struct os_unfair_lock_s { unsigned int _os_unfair_lock_opaque; } _lock;
    CGPoint _initialOrigin;
    CGPoint _initialVelocity;
    CGPoint _destinationOrigin;
    CGRect _documentFrame;
    CGPoint _constrainedClippingOrigin;
    CGSize _clippingSize;
    CGSize _tolerance;
    double _decelerationRate;
    struct { unsigned int shouldRoundCalculations:1; unsigned int reserved:31; } _flags;
}
@property signed char shouldRoundCalculations;
@property CGSize tolerance;
@property CGPoint destinationOrigin;
@property(readonly) double durationUntilStop;
@property CGPoint initialOrigin;
@property CGPoint initialVelocity;
@property CGRect documentFrame;
@property double decelerationRate;
@property double horizontalScrollDecelerationFactor;
@property double verticalScrollDecelerationFactor;
@property CGPoint constrainedClippingOrigin;
@property CGSize clippingSize;
- (CGPoint)positionAfterDuration:(double)duration;
- (CGPoint)velocityVectorAfterDuration:(double)duration;
- (double)velocityAfterDuration:(double)duration;
- (void)calculateDestination;
- (void)calculateToReachDestination;
@end
