// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>
NS_ASSUME_NONNULL_BEGIN
@interface NSFloatRange : NSObject <NSCopying, NSSecureCoding> {
@private double _location; double _length;
}
+ (instancetype)rangeWithLocation:(double)location length:(double)length;
- (instancetype)initWithLocation:(double)location length:(double)length;
@property (readonly) double location;
@property (readonly) double length;
- (BOOL)isEqualToRange:(NSFloatRange *)range;
- (NSFloatRange *)intersectionWithRange:(NSFloatRange *)range;
- (NSRange)rangeValue;
@end
NS_ASSUME_NONNULL_END
