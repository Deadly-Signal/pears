// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <CoreGraphics/CGColorSpace.h>
#import <CoreGraphics/CGColor.h>

@interface NSColorGamut : NSObject <NSCopying>
+ (instancetype)emptyGamut;
+ (instancetype)infiniteGamut;
+ (instancetype)gamutWithCGColorSpace:(CGColorSpaceRef)space;
@property (nonatomic, readonly, getter=isEmpty) BOOL empty;
@property (nonatomic, readonly, getter=isInfinite) BOOL infinite;
@property (nonatomic, readonly) double volume;
- (BOOL)isEqualToGamut:(NSColorGamut *)gamut;
- (BOOL)containsCGColor:(CGColorRef)color;
- (BOOL)containsGamut:(NSColorGamut *)gamut;
- (BOOL)intersectsGamut:(NSColorGamut *)gamut;
- (NSColorGamut *)unionWithGamut:(NSColorGamut *)gamut;
- (NSColorGamut *)intersectionWithGamut:(NSColorGamut *)gamut;
@end
