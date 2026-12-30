// SPDX-License-Identifier: MIT
#import <AppKit/NSVisualEffectView.h>

@implementation NSVisualEffectView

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
- (void)setMaterial:(NSVisualEffectMaterial)value
{
    if (_material == value)
        return;
    _material = value;
    // TODO: Discard cached material layers and invalidate preferred appearance.
    [self setNeedsDisplay:YES];
}

- (NSVisualEffectBlendingMode)blendingMode { return _blendingMode; }
- (void)setBlendingMode:(NSVisualEffectBlendingMode)value
{
    if (_blendingMode == value)
        return;
    _blendingMode = value;
    // TODO: Invalidate material-layer and backdrop-group derivations.
    [self setNeedsDisplay:YES];
}

- (NSVisualEffectState)state { return _state; }
- (void)setState:(NSVisualEffectState)value
{
    if (_state == value)
        return;
    _state = value;
    // TODO: Resolve follows-window state from the owning window's key state.
    [self setNeedsDisplay:YES];
}

- (NSImage *)maskImage { return _maskImage; }
- (void)setMaskImage:(NSImage *)image
{
    if (_maskImage == image)
        return;
    _maskImage = image;
    // TODO: Regenerate the cached fill mask at the material's effective scale.
    [self setNeedsDisplay:YES];
}

- (BOOL)isEmphasized { return _emphasized; }
- (BOOL)emphasized { return _emphasized; }
- (void)setEmphasized:(BOOL)value
{
    value = value != NO;
    if (_emphasized == value)
        return;
    _emphasized = value;
    [self setNeedsDisplay:YES];
}

- (BOOL)appearsDarker { return _appearsDarker; }
- (void)setAppearsDarker:(BOOL)value
{
    value = value != NO;
    if (_appearsDarker == value)
        return;
    _appearsDarker = value;
    // TODO: Apply the darkening choice to the effective material recipe.
    [self setNeedsDisplay:YES];
}

- (NSString *)_groupName { return _groupName; }
- (void)_setGroupName:(NSString *)name
{
    if (_groupName == name || [_groupName isEqualToString:name])
        return;
    _groupName = [name copy];
    [self setNeedsDisplay:YES];
}

- (double)_materialCornerRadius { return _materialCornerRadius; }
- (void)_setMaterialCornerRadius:(double)value
{
    value = value < 0 ? 0 : value;
    if (_materialCornerRadius == value)
        return;
    _materialCornerRadius = value;
    [self setNeedsDisplay:YES];
}

- (BOOL)_useContinuousCorners { return _useContinuousCorners; }
- (void)_setUseContinuousCorners:(BOOL)value
{
    value = value != NO;
    if ((_useContinuousCorners != 0) == value)
        return;
    _useContinuousCorners = value ? 1u : 0u;
    [self setNeedsDisplay:YES];
}

- (BOOL)inheritsBlendGroup { return _inheritsBlendGroup; }
- (void)setInheritsBlendGroup:(BOOL)value
{
    value = value != NO;
    if (_inheritsBlendGroup == value)
        return;
    _inheritsBlendGroup = value;
    [self setNeedsDisplay:YES];
}

// NSVisualEffectView does not contribute an opaque interior background style.
- (long long)interiorBackgroundStyle { return 0; }
- (BOOL)allowsVibrancy { return YES; }

@end
