// SPDX-License-Identifier: MIT
#import <AppKit/NSVisualEffectView.h>
#import <AppKit/NSWindow.h>

@interface NSVisualEffectView (PearsMaskCacheTestPrivate)
- (void)_freeCachedMaskImages;
- (NSImage *)_generateMaskImageWithCurrentFillColor;
- (BOOL)_cachedFillMaskMatchesCurrentBackingScale;
- (BOOL)_needsDarkening;
- (void)viewDidChangeEffectiveAppearance;
@end

@interface PearsInvalidationVisualEffectView : NSVisualEffectView {
    unsigned int _invalidationCount;
    unsigned int _materialReactionCount;
    unsigned int _maskCacheInvalidationCount;
}
- (unsigned int)invalidationCount;
- (unsigned int)materialReactionCount;
- (unsigned int)maskCacheInvalidationCount;
@end

@implementation PearsInvalidationVisualEffectView
- (void)setNeedsDisplay:(BOOL)needsDisplay
{
    if (needsDisplay)
        _invalidationCount++;
    [super setNeedsDisplay:needsDisplay];
}
- (unsigned int)invalidationCount { return _invalidationCount; }
- (void)_reactToMaterialChangeDiscardingMaterialLayers:(BOOL)discardLayers
    invalidatingPreferredAppearance:(BOOL)invalidateAppearance
{
    _materialReactionCount++;
    [super _reactToMaterialChangeDiscardingMaterialLayers:discardLayers
        invalidatingPreferredAppearance:invalidateAppearance];
}
- (unsigned int)materialReactionCount { return _materialReactionCount; }
- (void)_freeCachedMaskImages
{
    _maskCacheInvalidationCount++;
    [super _freeCachedMaskImages];
}
- (unsigned int)maskCacheInvalidationCount { return _maskCacheInvalidationCount; }
@end

@interface PearsKeyStateWindow : NSWindow
@property (nonatomic) BOOL keyForTest;
@end

@implementation PearsKeyStateWindow
- (BOOL)isKeyWindow { return self.keyForTest; }
@end

@interface PearsKeyStateVisualEffectView : NSVisualEffectView
@property (nonatomic, strong) NSWindow *windowForTest;
@end

@implementation PearsKeyStateVisualEffectView
- (NSWindow *)window { return self.windowForTest; }
@end

int main(void)
{
    PearsInvalidationVisualEffectView *view = [[PearsInvalidationVisualEffectView alloc]
        initWithFrame:NSMakeRect(2, 3, 40, 50)];
    if (view.material != NSVisualEffectMaterialAppearanceBased ||
        view.blendingMode != NSVisualEffectBlendingModeBehindWindow ||
        view.state != NSVisualEffectStateFollowsWindowActiveState)
        return 1;
    if (view.invalidationCount != 0)
        return 2;
    PearsInvalidationVisualEffectView *cacheView =
        [[PearsInvalidationVisualEffectView alloc] initWithFrame:NSZeroRect];
    NSImage *mask = [[NSImage alloc] initWithSize:NSMakeSize(8, 8)];
    cacheView.maskImage = mask;
    if (cacheView.maskCacheInvalidationCount != 1)
        return 16;
    cacheView.maskImage = mask;
    if (cacheView.maskCacheInvalidationCount != 1)
        return 17;
    [cacheView setFrameSize:NSMakeSize(41, 50)];
    if (cacheView.maskCacheInvalidationCount != 2)
        return 18;
    cacheView.materialCornerRadius = 4;
    if ([cacheView _generateMaskImageWithCurrentFillColor] == nil)
        return 24;
    if (![cacheView _cachedFillMaskMatchesCurrentBackingScale])
        return 26;
    [cacheView viewDidMoveToWindow];
    if (cacheView.maskCacheInvalidationCount != 3 ||
        [cacheView _cachedFillMaskMatchesCurrentBackingScale])
        return 27;

    PearsKeyStateVisualEffectView *keyStateView =
        [[PearsKeyStateVisualEffectView alloc] initWithFrame:NSZeroRect];
    PearsKeyStateWindow *keyStateWindow = [[PearsKeyStateWindow alloc] init];
    keyStateView.windowForTest = keyStateWindow;
    [keyStateView _windowChangedKeyState];
    if (keyStateView.state != NSVisualEffectStateInactive)
        return 11;
    keyStateWindow.keyForTest = YES;
    [keyStateView _windowChangedKeyState];
    if (keyStateView.state != NSVisualEffectStateInactive)
        return 13;
    keyStateView.state = NSVisualEffectStateActive;
    keyStateWindow.keyForTest = NO;
    [keyStateView _windowChangedKeyState];
    if (keyStateView.state != NSVisualEffectStateActive)
        return 14;

    view.material = NSVisualEffectMaterialSidebar;
    if (view.invalidationCount != 1 || view.materialReactionCount != 1)
        return 3;
    [view viewDidChangeEffectiveAppearance];
    if (view.invalidationCount != 2 || view.materialReactionCount != 2)
        return 23;
    view.material = NSVisualEffectMaterialSidebar;
    if (view.invalidationCount != 2)
        return 4;
    view.blendingMode = NSVisualEffectBlendingModeWithinWindow;
    view.state = NSVisualEffectStateActive;
    view.emphasized = YES;
    view.appearsDarker = YES;
    if (![view _needsDarkening])
        return 19;
    view.materialCornerRadius = 8.5;
    view.useContinuousCorners = YES;
    view.inheritsBlendGroup = YES;
    view.groupName = @"test-group";
    if (view.invalidationCount != 10)
        return 5;
    if (view.material != NSVisualEffectMaterialSidebar ||
        view.blendingMode != NSVisualEffectBlendingModeWithinWindow ||
        view.state != NSVisualEffectStateActive || !view.isEmphasized ||
        !view.appearsDarker || view.materialCornerRadius != 8.5 ||
        !view.useContinuousCorners || !view.inheritsBlendGroup ||
        ![view.groupName isEqualToString:@"test-group"])
        return 6;

    view.materialCornerRadius = -1;
    if (view.materialCornerRadius != 0 || view.invalidationCount != 10)
        return 7;

    view.state = NSVisualEffectStateActive;
    view.emphasized = YES;
    view.appearsDarker = YES;
    if (![view _needsDarkening])
        return 20;
    view.blendingMode = NSVisualEffectBlendingModeWithinWindow;
    view.useContinuousCorners = YES;
    view.inheritsBlendGroup = YES;
    view.groupName = @"test-group";
    if (view.invalidationCount != 10)
        return 8;
    view.appearsDarker = NO;
    if ([view _needsDarkening] || view.invalidationCount != 11)
        return 21;
    view.appearsDarker = NO;
    if (view.invalidationCount != 11)
        return 22;
    view.material = (NSVisualEffectMaterial)999;
    if (view.material != (NSVisualEffectMaterial)999 || view.invalidationCount != 13 ||
        view.materialReactionCount != 3)
        return 10;
    view.state = NSVisualEffectStateFollowsWindowActiveState;
    [view _windowChangedKeyState];
    if (view.state != NSVisualEffectStateFollowsWindowActiveState ||
        view.invalidationCount != 14)
        return 12;
    return view.allowsVibrancy && view.interiorBackgroundStyle == 0 ? 0 : 9;
}
