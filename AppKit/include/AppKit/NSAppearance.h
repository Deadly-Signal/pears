// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSEdgeInsets.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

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
+ (BOOL)supportsSecureCoding;
+ (void)_performWithCurrentAppearance:(NSAppearance *)appearance usingBlock:(void (^)(void))block;
+ (void)_setSystemAppearanceTestingOverride:(long long)override;
+ (void)_setSystemAppearanceTestingOverrides:(unsigned long long)overrides;
+ (unsigned long long)_effectiveSystemAppearanceOverrides;
+ (NSAppearance *)_aquaAppearance;
+ (NSAppearance *)_darkAquaAppearance;
+ (NSAppearance *)_aquaAppearanceWithAccessibility:(BOOL)accessibility;
+ (NSAppearance *)_darkAquaAppearanceWithAccessibility:(BOOL)accessibility;
+ (NSAppearance *)_applicationAppearance;
+ (NSAppearance *)_systemAppearanceProxy;
+ (NSAppearance *)_menuBarAppearanceProxy;
+ (NSAppearance *)_vibrantDarkAppearance;
+ (NSAppearance *)_vibrantLightAppearance;
+ (NSAppearance *)_fauxVibrantDarkAppearance;
+ (NSAppearance *)_fauxVibrantLightAppearance;
+ (NSAppearance *)_contentBackgroundAppearance;
+ (NSAppearance *)_controlStripAppearance;
+ (NSAppearance *)_syrahAppearance;
+ (NSAppearance *)_functionRowAppearance;
+ (id)colorByAdjustingLightnessOfColor:(id)color darker:(BOOL)darker;
- (instancetype)initWithAppearanceNamed:(NSAppearanceName)name bundle:(id)bundle;
@property (readonly, copy) NSAppearanceName name;
@property (readonly) BOOL allowsVibrancy;
@property (readonly, copy) NSString *uniqueIdentifier;
@property (readonly) id tintColor;
- (void)encodeWithCoder:(id)coder;
- (instancetype)initWithCoder:(id)coder;
- (BOOL)_backstoppedByFullAppearance;
- (BOOL)_isFauxVibrant;
- (BOOL)_wantsSolarium;
- (double)_textGlyphBrightnessMultiplier;
- (unsigned long long)_textGlyphColorTemperature;
- (BOOL)_prefersMoreHorizontalContentIndicators;
- (BOOL)_prefersSliderAccessoryStepBehavior;
- (NSSize)_minimumSizeForStandardButton;
- (NSSize)_minimumSizeForToolbarButton;
- (NSSize)_minimumSizeForSmallToolbarButton;
- (NSSize)_minimumSizeForCompressedButton;
- (NSSize)_minimumSizeForStandardSegment;
- (NSSize)_minimumSizeForCompressedSegment;
- (double)_maxScaleFactor;
- (BOOL)_allowsScrollers;
- (BOOL)_disallowsFontSmoothing;
- (id)_appearanceForNonVibrantContent;
- (BOOL)_allowsVibrancyForColor:(id)color;
- (BOOL)_allowsVibrancyForForegroundColorsInAttributedString:(id)string;
- (NSSize)_intrinsicContentSizeForWidget:(id)widget;
- (NSEdgeInsets)_alignmentRectInsetsForWidget:(id)widget;
- (BOOL)_allowsCustomControlTintColors;
- (BOOL)_allowsSystemControlTintColors;
- (id)_bundle;
- (void *)_coreUIRenderer;
- (id)_coreUICatalog;
- (void)_initializeCoreUI;
- (NSAppearanceName)bestMatchFromAppearancesWithNames:(NSArray<NSAppearanceName> *)names;
- (void)performAsCurrentDrawingAppearance:(void (^)(void))block;
@end
