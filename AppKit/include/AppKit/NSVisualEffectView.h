// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSGeometry.h>
#import <AppKit/NSView.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>

@class CALayer;

typedef long long NSVisualEffectMaterial;
enum {
    NSVisualEffectMaterialAppearanceBased = 0,
    NSVisualEffectMaterialLight = 1,
    NSVisualEffectMaterialDark = 2,
    NSVisualEffectMaterialTitlebar = 3,
    NSVisualEffectMaterialSelection = 4,
    NSVisualEffectMaterialMenu = 5,
    NSVisualEffectMaterialPopover = 6,
    NSVisualEffectMaterialSidebar = 7,
    NSVisualEffectMaterialHeaderView = 10,
    NSVisualEffectMaterialSheet = 11,
    NSVisualEffectMaterialWindowBackground = 12,
    NSVisualEffectMaterialHUDWindow = 13,
    NSVisualEffectMaterialFullScreenUI = 15,
    NSVisualEffectMaterialToolTip = 17,
    NSVisualEffectMaterialContentBackground = 18,
    NSVisualEffectMaterialUnderWindowBackground = 21,
    NSVisualEffectMaterialUnderPageBackground = 22
};

typedef long long NSVisualEffectBlendingMode;
enum {
    NSVisualEffectBlendingModeBehindWindow = 0,
    NSVisualEffectBlendingModeWithinWindow = 1
};

typedef long long NSVisualEffectState;
enum {
    NSVisualEffectStateFollowsWindowActiveState = 0,
    NSVisualEffectStateActive = 1,
    NSVisualEffectStateInactive = 2
};

@interface NSVisualEffectView : NSView {
@private
    CALayer *_materialLayerActive;
    CALayer *_materialLayerInactive;
    long long _material;
    long long _blendingMode;
    long long _state;
    NSImage *_cachedFillMaskImage;
    NSString *_groupName;
    NSDictionary *_coreUIOptions;
    NSDictionary *_coreUIMetadata;
    CALayer *_colorFillLayer;
    NSImage *_maskImage;
    double _materialCornerRadius;
    unsigned int _clear : 1;
    unsigned int _emphasized : 1;
    unsigned int _appearsDarker : 1;
    unsigned int _inheritsBlendGroup : 1;
    unsigned int _hasSetUsesMaterialPreferredAppearance : 1;
    unsigned int _usesMaterialPreferredAppearance : 1;
    unsigned int _forcesArtificialChameleon : 1;
    unsigned int _useContinuousCorners;
}
- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic) NSVisualEffectMaterial material;
@property (nonatomic) NSVisualEffectBlendingMode blendingMode;
@property (nonatomic) NSVisualEffectState state;
@property (nonatomic, strong) NSImage *maskImage;
@property (nonatomic, getter=isEmphasized) BOOL emphasized;
@property (nonatomic) BOOL appearsDarker;
@property (nonatomic, copy, getter=_groupName, setter=_setGroupName:)
    NSString *groupName;
@property (nonatomic, getter=_materialCornerRadius,
    setter=_setMaterialCornerRadius:) double materialCornerRadius;
@property (nonatomic, getter=_useContinuousCorners,
    setter=_setUseContinuousCorners:) BOOL useContinuousCorners;
@property (nonatomic, readonly) long long interiorBackgroundStyle;
@property (nonatomic, readonly) BOOL allowsVibrancy;
@property (nonatomic) BOOL inheritsBlendGroup;
- (NSColor *)_currentFillColor;
- (NSImage *)_effectiveMaskImage;
- (void)_reactToMaterialChangeDiscardingMaterialLayers:(BOOL)discardLayers
    invalidatingPreferredAppearance:(BOOL)invalidateAppearance;
- (void)_windowChangedKeyState;
@end
