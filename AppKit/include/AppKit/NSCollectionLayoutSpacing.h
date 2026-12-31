// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@interface _NSCollectionLayoutSpacing : NSObject <NSCopying> {
@private double _spacing; signed char _isFlexible;
}
@property (readonly, nonatomic) double spacing;
@property (readonly, nonatomic) signed char isFlexibleSpacing;
@property (readonly, nonatomic) signed char isFixedSpacing;
+ (instancetype)defaultSpacing;
+ (instancetype)fixedSpacing:(double)value;
+ (instancetype)flexibleSpacing:(double)value;
- (instancetype)initWithSpacing:(double)value flexible:(signed char)flexible;
@end
