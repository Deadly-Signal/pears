// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSColor;

typedef long NSTextEncapsulationStyle;

@interface NSTextEncapsulation : NSObject
@property (nonatomic) NSTextEncapsulationStyle style;
@property (nonatomic) double scale;
@property (nonatomic) double strength;
@property (nonatomic, retain) NSColor *color;
@property (nonatomic, copy) NSString *plainText;
- (instancetype)initWithStyle:(NSTextEncapsulationStyle)style
                        scale:(double)scale
                     strength:(double)strength
                        color:(NSColor *)color
                    plainText:(NSString *)plainText;
@end
