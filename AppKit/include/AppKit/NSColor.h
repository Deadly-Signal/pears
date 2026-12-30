// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@interface NSColor : NSObject <NSCopying>
// Standard and system factory results are cached per receiver class.
+ (instancetype)colorWithCalibratedRed:(double)red
                                  green:(double)green
                                   blue:(double)blue
                                  alpha:(double)alpha;
+ (instancetype)colorWithCalibratedWhite:(double)white alpha:(double)alpha;
+ (instancetype)colorWithCalibratedHue:(double)hue
                            saturation:(double)saturation
                            brightness:(double)brightness
                                 alpha:(double)alpha;
+ (instancetype)blackColor;
+ (instancetype)whiteColor;
+ (instancetype)grayColor;
+ (instancetype)darkGrayColor;
+ (instancetype)lightGrayColor;
+ (instancetype)redColor;
+ (instancetype)greenColor;
+ (instancetype)blueColor;
+ (instancetype)clearColor;
+ (instancetype)controlTextColor;
+ (instancetype)disabledControlTextColor;
+ (instancetype)selectedControlColor;
+ (instancetype)selectedControlTextColor;
+ (instancetype)controlBackgroundColor;
+ (instancetype)windowBackgroundColor;
+ (instancetype)textColor;
+ (instancetype)textBackgroundColor;
+ (instancetype)contentBackgroundColor;
@property (nonatomic, readonly) double redComponent;
@property (nonatomic, readonly) double greenComponent;
@property (nonatomic, readonly) double blueComponent;
@property (nonatomic, readonly) double alphaComponent;
- (void)getRed:(double *)red green:(double *)green blue:(double *)blue alpha:(double *)alpha;
- (void)getWhite:(double *)white alpha:(double *)alpha;
- (void)getHue:(double *)hue saturation:(double *)saturation brightness:(double *)brightness alpha:(double *)alpha;
- (double)hueComponent;
- (double)saturationComponent;
- (double)brightnessComponent;
- (double)whiteComponent;
- (void)getComponents:(double *)components;
- (long)numberOfComponents;
- (instancetype)colorWithAlphaComponent:(double)alpha;
- (instancetype)blendedColorWithFraction:(double)fraction ofColor:(NSColor *)color;
- (unsigned long)hash;
- (BOOL)isEqual:(id)object;
- (void)set;
- (void)setFill;
- (void)setStroke;
@end

void NSRectFill(NSRect rect);
void NSFrameRect(NSRect rect);
