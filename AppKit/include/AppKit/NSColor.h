// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSCoder.h>

@class NSColorSpace, NSImage, NSAppearance, NSArray;

@interface NSColor : NSObject <NSCopying, NSSecureCoding>
// Standard and system factory results are cached per receiver class.
+ (instancetype)colorWithCalibratedRed:(double)red
                                  green:(double)green
                                   blue:(double)blue
                                  alpha:(double)alpha;
+ (instancetype)colorWithCalibratedWhite:(double)white alpha:(double)alpha;
+ (instancetype)colorWithDeviceRed:(double)red green:(double)green blue:(double)blue alpha:(double)alpha;
+ (instancetype)colorWithDeviceWhite:(double)white alpha:(double)alpha;
+ (instancetype)colorWithDeviceHue:(double)hue saturation:(double)saturation brightness:(double)brightness alpha:(double)alpha;
+ (instancetype)colorWithDeviceCyan:(double)cyan magenta:(double)magenta yellow:(double)yellow black:(double)black alpha:(double)alpha;
+ (instancetype)colorWithColorSpace:(NSColorSpace *)space components:(const double *)components count:(long)count;
+ (instancetype)colorWithPatternImage:(NSImage *)image;
+ (instancetype)colorWithCatalogName:(id)catalogName colorName:(id)colorName;
+ (instancetype)colorNamed:(id)name;
+ (instancetype)colorNamed:(id)name bundle:(id)bundle;
+ (instancetype)colorWithName:(id)name dynamicProvider:(id)provider;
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
+ (instancetype)labelColor;
+ (instancetype)secondaryLabelColor;
+ (instancetype)tertiaryLabelColor;
+ (instancetype)quaternaryLabelColor;
+ (instancetype)placeholderTextColor;
+ (instancetype)separatorColor;
+ (instancetype)selectedContentBackgroundColor;
+ (instancetype)unemphasizedSelectedContentBackgroundColor;
+ (instancetype)linkColor;
+ (instancetype)controlAccentColor;
+ (instancetype)systemBlueColor;
+ (instancetype)systemRedColor;
+ (instancetype)systemOrangeColor;
+ (instancetype)systemYellowColor;
+ (instancetype)systemGreenColor;
+ (instancetype)systemMintColor;
+ (instancetype)systemTealColor;
+ (instancetype)systemCyanColor;
+ (instancetype)systemIndigoColor;
+ (instancetype)systemPurpleColor;
+ (instancetype)systemPinkColor;
+ (instancetype)systemBrownColor;
+ (instancetype)systemGrayColor;
+ (instancetype)systemFillColor;
+ (instancetype)secondarySystemFillColor;
+ (instancetype)tertiarySystemFillColor;
+ (instancetype)quaternarySystemFillColor;
+ (instancetype)quinarySystemFillColor;
+ (instancetype)gridColor;
+ (instancetype)headerTextColor;
+ (NSArray *)alternatingContentBackgroundColors;
@property (nonatomic, readonly) double redComponent;
@property (nonatomic, readonly) double greenComponent;
@property (nonatomic, readonly) double blueComponent;
@property (nonatomic, readonly) double alphaComponent;
@property (nonatomic, readonly) double cyanComponent;
@property (nonatomic, readonly) double magentaComponent;
@property (nonatomic, readonly) double yellowComponent;
@property (nonatomic, readonly) double blackComponent;
@property (nonatomic, readonly, retain) NSColorSpace *colorSpace;
@property (nonatomic, readonly, retain) NSImage *patternImage;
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
- (instancetype)colorUsingColorSpace:(NSColorSpace *)space;
- (instancetype)colorUsingColorSpaceName:(id)name;
- (void)getCyan:(double *)cyan magenta:(double *)magenta yellow:(double *)yellow black:(double *)black alpha:(double *)alpha;
- (void)encodeWithCoder:(NSCoder *)coder;
- (instancetype)initWithCoder:(NSCoder *)coder;
- (unsigned long)hash;
- (BOOL)isEqual:(id)object;
- (void)set;
- (void)setFill;
- (void)setStroke;
@end

void NSRectFill(NSRect rect);
void NSFrameRect(NSRect rect);
