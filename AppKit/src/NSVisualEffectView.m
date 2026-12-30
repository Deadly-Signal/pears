// SPDX-License-Identifier: MIT
#import <AppKit/NSVisualEffectView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSScreen.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

@interface NSVisualEffectView (PearsMaterialChangePrivate)
- (void)didChangeValueForKey:(NSString *)key;
- (void)_updateWithinWindowBackdropLayerGroupName;
- (void)_freeCachedMaskImages;
- (void)_removeColorFillLayerIfNeeded;
- (void)_removeMaterialLayerIfNeeded;
- (void)_updateClearState;
- (void)_updateColorFillLayer;
- (void)_updateMaterialLayer;
- (void)viewDidChangeEffectiveAppearance;
- (void)_windowChangedKeyState;
- (NSImage *)_generateMaskImageWithCurrentFillColor;
- (NSImage *)_effectiveMaskImage;
- (NSColor *)_currentFillColor;
@end

static const void *PearsVisualEffectMaskScaleKey = &PearsVisualEffectMaskScaleKey;
@interface NSVisualEffectView (PearsRepresentativeMaterialColor)
+ (NSColor *)_representativeColorForMaterial:(long long)material
                                    isActive:(signed char)active;
@end

@interface NSWindow (PearsVisualEffectBackingScreenPrivate)
@property (nonatomic, readonly) NSScreen *screen;
@end

@interface NSImage (PearsDrawingHandlerPrivate)
+ (instancetype)imageWithSize:(NSSize)size
                      flipped:(BOOL)flipped
              drawingHandler:(BOOL (^)(NSRect destinationRect))handler;
@end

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
    [self _reactToMaterialChangeDiscardingMaterialLayers:YES
        invalidatingPreferredAppearance:YES];
}

- (NSVisualEffectBlendingMode)blendingMode { return _blendingMode; }
- (void)setBlendingMode:(NSVisualEffectBlendingMode)value
{
    if (_blendingMode == value)
        return;
    _blendingMode = value;
    [self didChangeValueForKey:@"effectiveWithinWindowBackdropGroupName"];
    [self _updateWithinWindowBackdropLayerGroupName];
    [self setNeedsDisplay:YES];
}

- (void)_reactToMaterialChangeDiscardingMaterialLayers:(BOOL)discardLayers
    invalidatingPreferredAppearance:(BOOL)invalidateAppearance
{
    // The material determines both cached CoreUI inputs and generated mask/fill
    // state. Drop all derived state before asking the view system to refresh.
    _coreUIOptions = nil;
    _coreUIMetadata = nil;
    [self _freeCachedMaskImages];
    [self _removeColorFillLayerIfNeeded];
    if (discardLayers)
        [self _removeMaterialLayerIfNeeded];
    [self _updateClearState];
    [self _updateColorFillLayer];
    [self _updateMaterialLayer];
    if (invalidateAppearance)
        [self viewDidChangeEffectiveAppearance];
    [self setNeedsDisplay:YES];
}

- (NSVisualEffectState)state { return _state; }
- (void)setState:(NSVisualEffectState)value
{
    if (_state == value)
        return;
    _state = value;
    [self _freeCachedMaskImages];
    [self _updateClearState];
    [self _updateColorFillLayer];
    [self _updateMaterialLayer];
    [self setNeedsDisplay:YES];
}

- (void)_windowChangedKeyState
{
    [super _windowChangedKeyState];
    if (_state == NSVisualEffectStateFollowsWindowActiveState &&
        !self.window.isKeyWindow)
        [self setState:NSVisualEffectStateInactive];
}

- (void)viewDidChangeEffectiveAppearance
{
    [super viewDidChangeEffectiveAppearance];
    // Appearance changes can alter CoreUI inputs and generated fill masks.
    [self _reactToMaterialChangeDiscardingMaterialLayers:YES
        invalidatingPreferredAppearance:NO];
}

- (NSImage *)maskImage { return _maskImage; }
- (void)setMaskImage:(NSImage *)image
{
    if (_maskImage == image)
        return;
    _maskImage = image;
    [self _freeCachedMaskImages];
    [self setNeedsDisplay:YES];
}

- (void)setFrameSize:(NSSize)size
{
    NSSize oldSize = self.frame.size;
    [super setFrameSize:size];
    if (oldSize.width != size.width || oldSize.height != size.height) {
        [self _freeCachedMaskImages];
        [self setNeedsDisplay:YES];
    }
}

- (void)viewDidMoveToWindow
{
    [super viewDidMoveToWindow];
    [self _freeCachedMaskImages];
    [self setNeedsDisplay:YES];
}

- (double)_currentMaskBackingScale
{
    double scale = self.window.screen.backingScaleFactor;
    return scale > 0.0 ? scale : 1.0;
}

- (BOOL)_cachedFillMaskMatchesCurrentBackingScale
{
    if (_cachedFillMaskImage == nil)
        return NO;
    NSNumber *cachedScale = objc_getAssociatedObject(self, PearsVisualEffectMaskScaleKey);
    return cachedScale != nil && cachedScale.doubleValue == [self _currentMaskBackingScale];
}

- (void)_freeCachedMaskImages
{
    _cachedFillMaskImage = nil;
    objc_setAssociatedObject(self, PearsVisualEffectMaskScaleKey, nil,
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // TODO: Invalidate any scale-specific CoreUI-backed raster representations
    // once this implementation can create and retain them.
}

- (NSImage *)_generateMaskImageWithCurrentFillColor
{
    if ([self _cachedFillMaskMatchesCurrentBackingScale])
        return _cachedFillMaskImage;
    if (_cachedFillMaskImage != nil)
        [self _freeCachedMaskImages];

    NSSize size = self.bounds.size;
    if (!(size.width > 0.0) || !(size.height > 0.0))
        return nil;

    NSColor *fillColor = [self _currentFillColor];
    if (fillColor == nil)
        return nil;

    _cachedFillMaskImage = [[NSImage alloc] initWithSize:size];
    _cachedFillMaskImage.backgroundColor = fillColor;
    objc_setAssociatedObject(self, PearsVisualEffectMaskScaleKey,
        @([self _currentMaskBackingScale]), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return _cachedFillMaskImage;
}

- (NSColor *)_currentFillColor
{
    BOOL active = _state == NSVisualEffectStateActive ||
        (_state == NSVisualEffectStateFollowsWindowActiveState &&
         self.window.isKeyWindow);
    NSColor *color = nil;
    if ([NSVisualEffectView respondsToSelector:
            @selector(_representativeColorForMaterial:isActive:)])
        color = [NSVisualEffectView _representativeColorForMaterial:_material
            isActive:active];
    if (color == nil) {
        switch (_material) {
        case NSVisualEffectMaterialDark:
        case NSVisualEffectMaterialHUDWindow:
            color = [NSColor colorWithCalibratedWhite:0.12 alpha:0.62];
            break;
        case NSVisualEffectMaterialLight:
        case NSVisualEffectMaterialTitlebar:
            color = [NSColor colorWithCalibratedWhite:0.92 alpha:0.58];
            break;
        case NSVisualEffectMaterialSelection:
            color = [NSColor selectedControlColor];
            break;
        case NSVisualEffectMaterialMenu:
        case NSVisualEffectMaterialPopover:
            color = [NSColor windowBackgroundColor];
            break;
        default:
            color = [NSColor controlBackgroundColor];
            break;
        }
    }
    if (!active)
        color = [color blendedColorWithFraction:0.18 ofColor:[NSColor grayColor]];
    if (_appearsDarker)
        color = [color blendedColorWithFraction:0.18 ofColor:[NSColor blackColor]];
    if (_emphasized)
        color = [color blendedColorWithFraction:0.12 ofColor:[NSColor whiteColor]];
    return color ?: [NSColor clearColor];
}

- (NSImage *)_effectiveMaskImage
{
    if (_maskImage != nil)
        return _maskImage;
    if (_materialCornerRadius > 0.0)
        return [self _generateMaskImageWithCurrentFillColor];
    NSSize size = self.bounds.size;
    if (!(size.width > 0.0) || !(size.height > 0.0))
        return nil;
    NSImage *mask = [[NSImage alloc] initWithSize:NSMakeSize(16.0, 16.0)];
    mask.backgroundColor = [NSColor whiteColor];
    return mask;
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
- (BOOL)_needsDarkening { return _appearsDarker; }
- (void)setAppearsDarker:(BOOL)value
{
    value = value != NO;
    if (_appearsDarker == value)
        return;
    _appearsDarker = value;
    [self didChangeValueForKey:@"effectiveWithinWindowBackdropGroupName"];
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
