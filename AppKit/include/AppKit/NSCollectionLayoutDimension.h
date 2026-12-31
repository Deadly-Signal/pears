// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@interface _NSCollectionLayoutDimension : NSObject <NSCopying> {
@private
    long long _semantic;
    double _dimension;
}
@property (readonly, nonatomic) double dimension;
@property (readonly, nonatomic) signed char isAbsolute;
@property (readonly, nonatomic) signed char isEstimated;
@property (readonly, nonatomic) signed char isFractionalWidth;
@property (readonly, nonatomic) signed char isFractionalHeight;
+ (instancetype)absolute:(double)value;
+ (instancetype)estimated:(double)value;
+ (instancetype)fractionalWidth:(double)value;
+ (instancetype)fractionalHeight:(double)value;
- (instancetype)initWithSemantic:(long long)semantic dimension:(double)value;
@end
