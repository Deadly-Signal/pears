// SPDX-License-Identifier: MIT
#import <AppKit/NSVisualEffectView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSScreen.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSCoder.h>
#import <objc/runtime.h>
#import <objc/message.h>

@interface NSView (PearsMaterialCodingPrivate)
- (instancetype)initWithCoder:(NSCoder *)coder;
- (void)encodeWithCoder:(NSCoder *)coder;
@end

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

- (void)_updateWithinWindowBackdropLayerGroupName
{
    // The host runtime does not expose WindowServer backdrop groups. Keep the
    // public state usable and let the local color fallback render safely.
    SEL setter = NSSelectorFromString(@"setName:");
    id hostLayer = (id)self.layer;
    if (hostLayer != nil && [hostLayer respondsToSelector:setter])
        ((void (*)(id, SEL, id))objc_msgSend)(hostLayer, setter, _groupName);
}

- (void)_removeColorFillLayerIfNeeded
{
    id layer = _colorFillLayer;
    SEL remove = NSSelectorFromString(@"removeFromSuperlayer");
    if (layer != nil && [layer respondsToSelector:remove])
        ((void (*)(id, SEL))objc_msgSend)(layer, remove);
    _colorFillLayer = nil;
}

- (void)_removeMaterialLayerIfNeeded
{
    SEL remove = NSSelectorFromString(@"removeFromSuperlayer");
    id active = (id)_materialLayerActive;
    id inactive = (id)_materialLayerInactive;
    if ([active respondsToSelector:remove])
        ((void (*)(id, SEL))objc_msgSend)(active, remove);
    if ([inactive respondsToSelector:remove])
        ((void (*)(id, SEL))objc_msgSend)(inactive, remove);
    _materialLayerActive = nil;
    _materialLayerInactive = nil;
}

- (void)_updateClearState
{
    _clear = (_material == NSVisualEffectMaterialAppearanceBased ||
              _material == NSVisualEffectMaterialWindowBackground) ? 1u : 0u;
}

- (void)_updateColorFillLayer
{
    if (!self.wantsLayer || self.layer == nil) {
        [self _removeColorFillLayerIfNeeded];
        return;
    }
    Class layerClass = NSClassFromString(@"CALayer");
    if (layerClass == Nil)
        return;
    if (_colorFillLayer == nil)
        _colorFillLayer = [[layerClass alloc] init];
    id layer = _colorFillLayer;
    NSColor *color = [self _currentFillColor];
    SEL cgColorSelector = NSSelectorFromString(@"CGColor");
    id cgColor = [color respondsToSelector:cgColorSelector]
        ? ((id (*)(id, SEL))objc_msgSend)(color, cgColorSelector) : nil;
    SEL backgroundSetter = NSSelectorFromString(@"setBackgroundColor:");
    if (cgColor != nil && [layer respondsToSelector:backgroundSetter])
        ((void (*)(id, SEL, id))objc_msgSend)(layer, backgroundSetter, cgColor);
    SEL frameSetter = NSSelectorFromString(@"setFrame:");
    if ([layer respondsToSelector:frameSetter])
        ((void (*)(id, SEL, CGRect))objc_msgSend)(layer, frameSetter, self.bounds);
    SEL add = NSSelectorFromString(@"addSublayer:");
    id hostLayer = (id)self.layer;
    if ([hostLayer respondsToSelector:add] &&
        [layer respondsToSelector:NSSelectorFromString(@"superlayer")] &&
        ((id (*)(id, SEL))objc_msgSend)(layer, NSSelectorFromString(@"superlayer")) == nil)
        ((void (*)(id, SEL, id))objc_msgSend)(hostLayer, add, layer);
}

- (void)_updateMaterialLayer
{
    // Probe optional CoreUI implementations at runtime: CoreUI is not part of
    // the public SDK and its class/selector surface varies between OS builds.
    NSArray *providerNames = @[@"CUIBackdropLayer", @"_CUIBackdropLayer",
                               @"NSVisualEffectBackdropLayer"];
    NSArray *providerSelectors = @[@"layerForVisualEffectView:"];
    for (NSString *className in providerNames) {
        Class provider = NSClassFromString(className);
        if (provider == Nil)
            continue;
        for (NSString *selectorName in providerSelectors) {
            SEL selector = NSSelectorFromString(selectorName);
            if (![provider respondsToSelector:selector])
                continue;
            id (*invoke)(id, SEL, id) = (id (*)(id, SEL, id))objc_msgSend;
            id layer = invoke(provider, selector, self);
            if (layer == nil || ![layer respondsToSelector:
                    NSSelectorFromString(@"setFrame:")])
                continue;
            [self _removeColorFillLayerIfNeeded];
            [self _removeMaterialLayerIfNeeded];
            _materialLayerActive = layer;
            id hostLayer = (id)self.layer;
            SEL add = NSSelectorFromString(@"addSublayer:");
            if ([hostLayer respondsToSelector:add])
                ((void (*)(id, SEL, id))objc_msgSend)(hostLayer, add, layer);
            return;
        }
    }
    // Public/portable fallback where the private provider hook is unavailable.
    [self _updateColorFillLayer];
}

- (void)drawRect:(NSRect)dirtyRect
{
    if (self.wantsLayer)
        return;
    NSRect rect = NSIntersectionRect(self.bounds, dirtyRect);
    if (NSIsEmptyRect(rect) || [NSGraphicsContext currentContext] == nil)
        return;
    [[self _currentFillColor] setFill];
    NSRectFill(rect);
}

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

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super initWithCoder:coder];
    if (self) {
        _material = NSVisualEffectMaterialAppearanceBased;
        _blendingMode = NSVisualEffectBlendingModeBehindWindow;
        _state = NSVisualEffectStateFollowsWindowActiveState;
        if ([coder containsValueForKey:@"NSVisualEffectMaterial"])
            self.material = [coder decodeIntegerForKey:@"NSVisualEffectMaterial"];
        if ([coder containsValueForKey:@"NSVisualEffectBlendingMode"])
            self.blendingMode = [coder decodeIntegerForKey:@"NSVisualEffectBlendingMode"];
        if ([coder containsValueForKey:@"NSVisualEffectState"])
            self.state = [coder decodeIntegerForKey:@"NSVisualEffectState"];
        self.emphasized = [coder decodeBoolForKey:@"NSVisualEffectEmphasized"];
        self.appearsDarker = [coder decodeBoolForKey:@"NSVisualEffectAppearsDarker"];
        self.maskImage = [coder decodeObjectForKey:@"NSVisualEffectMaskImage"];
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [super encodeWithCoder:coder];
    [coder encodeInteger:_material forKey:@"NSVisualEffectMaterial"];
    [coder encodeInteger:_blendingMode forKey:@"NSVisualEffectBlendingMode"];
    [coder encodeInteger:_state forKey:@"NSVisualEffectState"];
    [coder encodeBool:_emphasized forKey:@"NSVisualEffectEmphasized"];
    [coder encodeBool:_appearsDarker forKey:@"NSVisualEffectAppearsDarker"];
    [coder encodeObject:_maskImage forKey:@"NSVisualEffectMaskImage"];
}

- (NSVisualEffectMaterial)material { return _material; }
- (void)setMaterial:(NSVisualEffectMaterial)value
{
    switch (value) {
    case NSVisualEffectMaterialAppearanceBased:
    case NSVisualEffectMaterialLight:
    case NSVisualEffectMaterialDark:
    case NSVisualEffectMaterialTitlebar:
    case NSVisualEffectMaterialSelection:
    case NSVisualEffectMaterialMenu:
    case NSVisualEffectMaterialPopover:
    case NSVisualEffectMaterialSidebar:
    case NSVisualEffectMaterialHeaderView:
    case NSVisualEffectMaterialSheet:
    case NSVisualEffectMaterialWindowBackground:
    case NSVisualEffectMaterialHUDWindow:
    case NSVisualEffectMaterialFullScreenUI:
    case NSVisualEffectMaterialToolTip:
    case NSVisualEffectMaterialContentBackground:
    case NSVisualEffectMaterialUnderWindowBackground:
    case NSVisualEffectMaterialUnderPageBackground:
        break;
    default:
        value = NSVisualEffectMaterialAppearanceBased;
        break;
    }
    if (_material == value)
        return;
    _material = value;
    [self _reactToMaterialChangeDiscardingMaterialLayers:YES
        invalidatingPreferredAppearance:YES];
}

- (NSVisualEffectBlendingMode)blendingMode { return _blendingMode; }
- (void)setBlendingMode:(NSVisualEffectBlendingMode)value
{
    if (value != NSVisualEffectBlendingModeBehindWindow &&
        value != NSVisualEffectBlendingModeWithinWindow)
        value = NSVisualEffectBlendingModeBehindWindow;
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
    if (value < NSVisualEffectStateFollowsWindowActiveState ||
        value > NSVisualEffectStateInactive)
        value = NSVisualEffectStateFollowsWindowActiveState;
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
    if (_state == NSVisualEffectStateFollowsWindowActiveState)
        [self setNeedsDisplay:YES];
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
    // Private providers may cache rasters on either material layer. Discarding
    // them here keeps scale/material transitions from reusing stale pixels.
    id activeLayer = (id)_materialLayerActive;
    id inactiveLayer = (id)_materialLayerInactive;
    for (id layer in @[activeLayer ?: [NSNull null],
                       inactiveLayer ?: [NSNull null]]) {
        SEL invalidate = NSSelectorFromString(@"invalidateContents");
        if (layer != [NSNull null] && [layer respondsToSelector:invalidate])
            ((void (*)(id, SEL))objc_msgSend)(layer, invalidate);
    }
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
         (self.window == nil || self.window.isKeyWindow));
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
    [self _updateColorFillLayer];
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
    [self _updateColorFillLayer];
    [self setNeedsDisplay:YES];
}

- (NSString *)_groupName { return _groupName; }
- (void)_setGroupName:(NSString *)name
{
    if (_groupName == name || [_groupName isEqualToString:name])
        return;
    _groupName = [name copy];
    [self _updateWithinWindowBackdropLayerGroupName];
    [self setNeedsDisplay:YES];
}

- (double)_materialCornerRadius { return _materialCornerRadius; }
- (void)_setMaterialCornerRadius:(double)value
{
    value = value < 0 ? 0 : value;
    if (_materialCornerRadius == value)
        return;
    _materialCornerRadius = value;
    [self _updateColorFillLayer];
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

- (BOOL)_shouldUseDarkAppearance
{
    id appearance = ((id (*)(id, SEL))objc_msgSend)(
        self, NSSelectorFromString(@"effectiveAppearance"));
    SEL matchSelector = NSSelectorFromString(
        @"bestMatchFromAppearancesWithNames:");
    if (![appearance respondsToSelector:matchSelector])
        return NO;
    id match = ((id (*)(id, SEL, id))objc_msgSend)(
        appearance, matchSelector,
        @[ @"NSAppearanceNameDarkAqua", @"NSAppearanceNameVibrantDark",
           @"NSAppearanceNameAccessibilityHighContrastDarkAqua" ]);
    return [match isEqual:@"NSAppearanceNameDarkAqua"] ||
           [match isEqual:@"NSAppearanceNameVibrantDark"] ||
           [match isEqual:@"NSAppearanceNameAccessibilityHighContrastDarkAqua"];
}

// TODO: Match AppKit's exact interior style mapping for all vibrant/high-
// contrast appearance variants; this reports the standard light/dark style.
- (long long)interiorBackgroundStyle
{
    return [self _shouldUseDarkAppearance] ? 1 : 0;
}
- (BOOL)allowsVibrancy { return YES; }
- (BOOL)isOpaque { return NO; }
- (BOOL)wantsUpdateLayer { return YES; }

- (void)updateLayer
{
    [self _updateClearState];
    [self _updateMaterialLayer];
}

- (void)viewWillMoveToWindow:(NSWindow *)window
{
    [super viewWillMoveToWindow:window];
}

- (NSView *)hitTest:(NSPoint)point
{
    // Material views are visual surfaces, not controls. Let content children
    // participate while keeping transparent uncovered regions click-through.
    NSView *hit = [super hitTest:point];
    return hit == self ? nil : hit;
}

- (id)accessibilityRole { return @"AXGroup"; }

- (void)addSubview:(NSView *)view
{
    [super addSubview:view];
    [self setNeedsDisplay:YES];
}


@end
