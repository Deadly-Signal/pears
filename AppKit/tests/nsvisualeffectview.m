// SPDX-License-Identifier: MIT
// Verifies model properties only; this slice does not perform visual effects.
#import <AppKit/NSVisualEffectView.h>

int main(void)
{
    NSVisualEffectView *view = [[NSVisualEffectView alloc]
        initWithFrame:NSMakeRect(2, 3, 40, 50)];
    if (view.material != NSVisualEffectMaterialAppearanceBased ||
        view.blendingMode != NSVisualEffectBlendingModeBehindWindow ||
        view.state != NSVisualEffectStateFollowsWindowActiveState)
        return 1;

    view.material = NSVisualEffectMaterialSidebar;
    view.blendingMode = NSVisualEffectBlendingModeWithinWindow;
    view.state = NSVisualEffectStateActive;
    view.emphasized = YES;
    view.appearsDarker = YES;
    view.materialCornerRadius = 8.5;
    view.useContinuousCorners = YES;
    view.inheritsBlendGroup = YES;
    view.groupName = @"test-group";
    if (view.material != NSVisualEffectMaterialSidebar ||
        view.blendingMode != NSVisualEffectBlendingModeWithinWindow ||
        view.state != NSVisualEffectStateActive || !view.isEmphasized ||
        !view.appearsDarker || view.materialCornerRadius != 8.5 ||
        !view.useContinuousCorners || !view.inheritsBlendGroup ||
        ![view.groupName isEqualToString:@"test-group"])
        return 2;

    view.materialCornerRadius = -1;
    return view.materialCornerRadius == 0 && view.allowsVibrancy &&
        view.interiorBackgroundStyle == 0 ? 0 : 3;
}
