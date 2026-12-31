// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>

@interface _NS1DVelocityFilter : NSObject
@property(nonatomic) double lastTimestamp;
@property(nonatomic, readonly) double filteredVelocity;
@property(nonatomic) double maxAllowedVelocity;
- (void)reset;
- (void)addDelta:(double)delta withTimestamp:(double)timestamp;
- (signed char)resetIfOutOfDate:(double)timestamp;
@end
