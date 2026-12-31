// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSString.h>
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wliteral-range"
#import <CoreGraphics/CGColorSpace.h>
#pragma clang diagnostic pop
#include <stdatomic.h>

typedef long long NSColorSpaceModel;
enum {
    NSColorSpaceModelUnknown = -1,
    NSColorSpaceModelGray = 0,
    NSColorSpaceModelRGB = 1,
    NSColorSpaceModelCMYK = 2,
    NSColorSpaceModelLAB = 3,
    NSColorSpaceModelDeviceN = 4,
    NSColorSpaceModelIndexed = 5,
    NSColorSpaceModelPattern = 6
};

@interface NSColorSpace : NSObject <NSSecureCoding> {
@private
    id _profile;
    struct {
        unsigned int colorSpaceID:8;
        unsigned int storageType:3;
        unsigned int replacedDuringUnarchiving:1;
        unsigned int x3:20;
        unsigned int x4:32;
    } _flags;
    _Atomic(struct CGColorSpace *) _cgColorSpace;
    _Atomic(struct CGColorTransform *) _cgColorTransform;
}
+ (instancetype)sRGBColorSpace;
+ (instancetype)genericRGBColorSpace;
+ (instancetype)deviceRGBColorSpace;
+ (instancetype)displayP3ColorSpace;
+ (instancetype)extendedSRGBColorSpace;
+ (instancetype)linearSRGBColorSpace;
+ (instancetype)extendedLinearSRGBColorSpace;
+ (instancetype)genericGrayColorSpace;
+ (instancetype)deviceGrayColorSpace;
+ (instancetype)genericGamma22GrayColorSpace;
+ (instancetype)extendedGenericGamma22GrayColorSpace;
+ (instancetype)genericCMYKColorSpace;
+ (instancetype)deviceCMYKColorSpace;
+ (instancetype)adobeRGB1998ColorSpace;
+ (instancetype)DCIP3ColorSpace;
+ (instancetype)_invertedDeviceGrayColorSpace;
+ (instancetype)_invertedGenericGrayColorSpace;
+ (instancetype)specialColorSpaceWithID:(int)identifier;
+ (instancetype)colorSpaceForColorSpaceName:(NSString *)name;
+ (instancetype)colorSpaceForCGColorSpace:(CGColorSpaceRef)space;
+ (NSArray *)availableColorSpacesWithModel:(NSColorSpaceModel)model;
- (instancetype)initWithCGColorSpace:(CGColorSpaceRef)space;
- (instancetype)initWithICCProfileData:(NSData *)data;
- (CGColorSpaceRef)CGColorSpace;
- (NSData *)ICCProfileData;
- (long long)numberOfColorComponents;
- (NSColorSpaceModel)colorSpaceModel;
- (NSString *)localizedName;
- (NSString *)description;
- (NSString *)colorSpaceName;
- (BOOL)allowsExtendedRange;
- (BOOL)isWideGamut;
- (BOOL)_isDeviceColorSpace;
- (int)_colorSpaceID;
- (struct CGColor *)_newCGColorByConvertingCGColor:(struct CGColor *)color;
@end
