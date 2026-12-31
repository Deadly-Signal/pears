// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
#import <CoreGraphics/CGGeometry.h>

@interface _NS2DVelocityFilter : NSObject
@property(nonatomic, readonly) double lastTimestamp;
@property(nonatomic, readonly) CGPoint filteredVelocity;
@property(nonatomic) double maxAllowedVelocity;
- (void)reset;
- (void)addDelta:(CGPoint)delta withTimestamp:(double)timestamp;
- (signed char)resetIfOutOfDate:(double)timestamp;
@end
