// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@class NSAppearance;
@class NSString;
@class NSArray;

typedef NSString *NSAppearanceName;

FOUNDATION_EXPORT NSAppearanceName const NSAppearanceNameAqua;
FOUNDATION_EXPORT NSAppearanceName const NSAppearanceNameDarkAqua;
FOUNDATION_EXPORT NSAppearanceName const NSAppearanceNameVibrantLight;
FOUNDATION_EXPORT NSAppearanceName const NSAppearanceNameVibrantDark;
FOUNDATION_EXPORT NSAppearanceName const NSAppearanceNameAccessibilityHighContrastAqua;
FOUNDATION_EXPORT NSAppearanceName const NSAppearanceNameAccessibilityHighContrastDarkAqua;
FOUNDATION_EXPORT NSAppearanceName const NSAppearanceNameAccessibilityHighContrastVibrantLight;
FOUNDATION_EXPORT NSAppearanceName const NSAppearanceNameAccessibilityHighContrastVibrantDark;

@protocol NSAppearanceCustomization <NSObject>
@property (nonatomic, strong) NSAppearance *appearance;
@property (nonatomic, readonly, strong) NSAppearance *effectiveAppearance;
@end

@interface NSAppearance : NSObject {
@private
    NSString *_name;
    id _bundle;
    void *_coreUIRenderer;
    id _coreUICatalog;
    int _defaultBlendMode;
    id _tintColor;
    id _cachedNormalizedBezelTintColor;
    double _bezelBrightness;
    double _glyphBrightness;
    unsigned long long _colorTemperature;
    id _functionRowAppearanceShouldChangeALSAttributesNotificationToken;
    double _maxScaleFactor;
    unsigned int _preventArchiving:1;
    unsigned int _allowsVibrancy:1;
    unsigned int _supportsWhitePointAdjustments:1;
    unsigned int _supportsBrightnessAdjustments:1;
    unsigned int _allowsSystemTintColors:1;
    unsigned int _allowsCustomTintColors:1;
    unsigned int _tintedWithSystemAccent:1;
    unsigned int _hasLightTintColor:1;
    unsigned int _calculatedHasLightTintColor:1;
    unsigned int _wantsSolarium:1;
    unsigned int _isFauxVibrant:1;
}
+ (instancetype)appearanceNamed:(NSAppearanceName)name;
+ (NSAppearance *)currentAppearance;
+ (void)setCurrentAppearance:(NSAppearance *)appearance;
+ (NSAppearance *)currentDrawingAppearance;
- (instancetype)initWithAppearanceNamed:(NSAppearanceName)name bundle:(id)bundle;
@property (readonly, copy) NSAppearanceName name;
@property (readonly) BOOL allowsVibrancy;
- (NSAppearanceName)bestMatchFromAppearancesWithNames:(NSArray<NSAppearanceName> *)names;
- (void)performAsCurrentDrawingAppearance:(void (^)(void))block;
@end
