// SPDX-License-Identifier: MIT
#import <AppKit/NSVisualEffectView.h>

@implementation NSVisualEffectView

// TODO: Build and invalidate material layers from state/window appearance.
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _material = NSVisualEffectMaterialAppearanceBased;
        _blendingMode = NSVisualEffectBlendingModeBehindWindow;
        _state = NSVisualEffectStateFollowsWindowActiveState;
    }
    return self;
}

- (NSVisualEffectMaterial)material { return _material; }
- (void)setMaterial:(NSVisualEffectMaterial)value { _material = value; }
- (NSVisualEffectBlendingMode)blendingMode { return _blendingMode; }
- (void)setBlendingMode:(NSVisualEffectBlendingMode)value { _blendingMode = value; }
- (NSVisualEffectState)state { return _state; }
- (void)setState:(NSVisualEffectState)value { _state = value; }
- (NSImage *)maskImage { return _maskImage; }
- (void)setMaskImage:(NSImage *)image { _maskImage = image; }
- (BOOL)isEmphasized { return _emphasized; }
- (BOOL)emphasized { return _emphasized; }
- (void)setEmphasized:(BOOL)value { _emphasized = value; }
- (BOOL)appearsDarker { return _appearsDarker; }
- (void)setAppearsDarker:(BOOL)value { _appearsDarker = value; }
- (NSString *)_groupName { return _groupName; }
- (void)_setGroupName:(NSString *)name { _groupName = [name copy]; }
- (double)_materialCornerRadius { return _materialCornerRadius; }
- (void)_setMaterialCornerRadius:(double)value
{
    _materialCornerRadius = value < 0 ? 0 : value;
}
- (BOOL)_useContinuousCorners { return _useContinuousCorners; }
- (void)_setUseContinuousCorners:(BOOL)value { _useContinuousCorners = value; }
- (BOOL)inheritsBlendGroup { return _inheritsBlendGroup; }
- (void)setInheritsBlendGroup:(BOOL)value { _inheritsBlendGroup = value; }

// This model does not calculate composited pixels or window appearance.
- (long long)interiorBackgroundStyle { return 0; }
- (BOOL)allowsVibrancy { return YES; }

@end
