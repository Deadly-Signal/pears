// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassView.h>
#import <AppKit/NSGlassContainerView.h>
#import <AppKit/NSGlassMaterialProviderPocketWrapper.h>
#import <AppKit/NSAdaptiveAppearanceView.h>
#import <AppKit/NSContentMaskingView.h>
#import <AppKit/NSBehindWindowVibrancyKillingView.h>

int main(void)
{
    NSGlassView *glass = [[NSGlassView alloc] initWithFrame:NSMakeRect(0, 0, 40, 20)];
    NSGlassContainerView *container =
        [[NSGlassContainerView alloc] initWithFrame:NSMakeRect(0, 0, 80, 40)];
    container.smoothness = 6.0;
    NSAdaptiveAppearanceView *adaptive =
        [[NSAdaptiveAppearanceView alloc] initWithFrame:NSZeroRect];
    [adaptive backdropLayer:nil didChangeLuma:0.8];
    NSContentMaskingView *masking =
        [[NSContentMaskingView alloc] initWithFrame:NSMakeRect(0, 0, 30, 15)];
    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    masking.contentView = content;
    [masking layout];
    NSBehindWindowVibrancyKillingView *marker =
        [[NSBehindWindowVibrancyKillingView alloc] initWithFrame:NSZeroRect];
    NSGlassMaterialProviderPocketWrapper *wrapper =
        [[NSGlassMaterialProviderPocketWrapper alloc]
            initWithGlassMaterialProviderPocket:nil];
    return glass != nil && container.smoothness == 6.0 && adaptive._luma == 0.8 &&
                   NSEqualSizes(content.frame.size, masking.bounds.size) &&
                   marker != nil && wrapper != nil
               ? 0 : 1;
}
