// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
#import <CoreGraphics/CGGeometry.h>
@interface _NSScrollingPredominantAxisFilter : NSObject
@property long long predominantAxisMode;
- (void)reset;
- (void)filterInputDelta:(CGPoint)delta timestamp:(double)timestamp outputDelta:(CGPoint *)output velocity:(CGPoint *)velocity;
- (signed char)resetIfOutOfDate:(double)timestamp;
@end
