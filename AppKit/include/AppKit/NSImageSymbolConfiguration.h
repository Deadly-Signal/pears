// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSColor.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSCoder;

@interface NSImageSymbolConfiguration : NSObject <NSCopying, NSSecureCoding> {
@package
    double _pointSize;
    double _weight;
    long long _scale;
    long long _renderingStyle;
    NSArray *_colors;
    signed char _prefersMulticolor;
    long long _variableValueMode;
    long long _colorRenderingMode;
}
+ (instancetype)configurationWithPointSize:(double)pointSize weight:(double)weight;
+ (instancetype)configurationWithPointSize:(double)pointSize weight:(double)weight scale:(long long)scale;
+ (instancetype)configurationWithTextStyle:(NSString *)style;
+ (instancetype)configurationWithTextStyle:(NSString *)style scale:(long long)scale;
+ (instancetype)configurationWithTextStyle:(NSString *)style scale:(long long)scale weight:(double)weight;
+ (instancetype)configurationWithScale:(long long)scale;
+ (instancetype)configurationWithHierarchicalColor:(NSColor *)color;
+ (instancetype)configurationWithHierarchicalColors:(NSArray *)colors;
+ (instancetype)configurationWithPaletteColors:(NSArray *)colors;
+ (instancetype)configurationWithColorRenderingMode:(long long)mode;
+ (instancetype)configurationPreferringColorRenderingMode:(long long)mode;
+ (instancetype)configurationPreferringHierarchical;
+ (instancetype)configurationWithVariableValueMode:(long long)mode;
+ (instancetype)configurationWithUnspecifiedValues;
+ (instancetype)configurationWithVariableValue:(double)value;
+ (instancetype)configurationWithVariableValue:(double)value variableValueMode:(long long)mode;
+ (instancetype)configurationWithPointSize:(double)pointSize weight:(double)weight scale:(long long)scale variableValue:(double)value variableValueMode:(long long)mode;
+ (instancetype)configurationPreferringContrast;
+ (instancetype)configurationPreferringMonochrome;
+ (instancetype)configurationPreferringMulticolor;
- (instancetype)configurationByApplyingConfiguration:(NSImageSymbolConfiguration *)configuration;
- (instancetype)initWithCoder:(NSCoder *)coder;
@property (readonly) double pointSize;
@property (readonly) double weight;
@property (readonly) long long scale;
@property (readonly) long long renderingStyle;
@property (readonly, copy) NSArray *colors;
@property (readonly) signed char prefersMulticolor;
@property (readonly) long long variableValueMode;
@property (readonly) long long colorRenderingMode;
@end
