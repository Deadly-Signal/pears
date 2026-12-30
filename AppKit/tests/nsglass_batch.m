// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassEffectView.h>
#import <AppKit/NSGlassEffectContainerView.h>
#import <AppKit/NSBackgroundExtensionView.h>
#import <AppKit/NSView.h>
#include <assert.h>
#include <math.h>

int main(void)
{
    NSGlassEffectContainerView *container =
        [[NSGlassEffectContainerView alloc] initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSView *host = [[NSView alloc] initWithFrame:NSZeroRect];
    container.contentView = host;
    NSGlassEffectView *glass =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(10, 10, 30, 20)];
    [host addSubview:glass];
    [container _setVibrantBlendingStyleForSubtree:5];
    assert(glass._enclosingGlassEffectContainerView == container);
    assert(glass._vibrantBlendingStyleForSubtree == 5);
    glass.cornerRadius = 100;
    assert(glass.cornerRadius == 100);
    [glass setFrameSize:NSMakeSize(8, 6)];
    assert(glass._cornerConfiguration != nil);
    glass.tintColor = [NSColor redColor];
    [glass setNeedsDisplay:YES];
    [glass viewDidChangeEffectiveAppearance];
    assert(glass.needsDisplay);

    NSBackgroundExtensionView *background =
        [[NSBackgroundExtensionView alloc] initWithFrame:NSMakeRect(0, 0, 120, 60)];
    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    background.contentView = content;
    background.widthConsumption = 0.5;
    [background layout];
    assert(isfinite(content.frame.size.width));
    assert(content.frame.size.width <= 60);
    background.clipsToBoundsToSafeArea = 1;
    background.disableBlurEffects = 1;
    [background layout];
    assert(background.clipsToBoundsToSafeArea);
    assert(background.disableBlurEffects);
    return 0;
}
