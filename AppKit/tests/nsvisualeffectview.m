// SPDX-License-Identifier: MIT
#import <AppKit/NSVisualEffectView.h>

@interface PearsInvalidationVisualEffectView : NSVisualEffectView {
    unsigned int _invalidationCount;
    unsigned int _materialReactionCount;
}
- (unsigned int)invalidationCount;
- (unsigned int)materialReactionCount;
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

    view.material = NSVisualEffectMaterialSidebar;
    if (view.invalidationCount != 1 || view.materialReactionCount != 1)
        return 3;
    view.material = NSVisualEffectMaterialSidebar;
    if (view.invalidationCount != 1)
        return 4;
    view.blendingMode = NSVisualEffectBlendingModeWithinWindow;
    view.state = NSVisualEffectStateActive;
    view.emphasized = YES;
    view.appearsDarker = YES;
    view.materialCornerRadius = 8.5;
    view.useContinuousCorners = YES;
    view.inheritsBlendGroup = YES;
    view.groupName = @"test-group";
    if (view.invalidationCount != 9)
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
    view.blendingMode = NSVisualEffectBlendingModeWithinWindow;
    view.useContinuousCorners = YES;
    view.inheritsBlendGroup = YES;
    view.groupName = @"test-group";
    if (view.invalidationCount != 10)
        return 8;
    view.material = (NSVisualEffectMaterial)999;
    if (view.material != (NSVisualEffectMaterial)999 || view.invalidationCount != 11 ||
        view.materialReactionCount != 2)
        return 10;
    return view.allowsVibrancy && view.interiorBackgroundStyle == 0 ? 0 : 9;
}
