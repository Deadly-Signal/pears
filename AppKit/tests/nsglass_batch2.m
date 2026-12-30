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
        [[NSGlassEffectContainerView alloc] initWithFrame:NSMakeRect(0, 0, 160, 100)];
    NSView *host = [[NSView alloc] initWithFrame:NSZeroRect];
    container.contentView = host;
    NSGlassEffectView *first =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(5, 5, 30, 20)];
    NSGlassEffectView *second =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(40, 5, 30, 20)];
    first._groupIdentifier = @"shared";
    second._groupIdentifier = @"shared";
    [host addSubview:first];
    [host addSubview:second];
    container.spacing = 12;
    [container _setVibrantBlendingStyleForSubtree:3];
    [container layout];
    assert(first._enclosingGlassEffectContainerView == container);
    assert(second._vibrantBlendingStyleForSubtree == 3);
    first._subduedState = 1;
    first._scrimState = 1;
    first._path = NULL;
    first.tintColor = [NSColor blueColor];
    [first renewGState];
    [host addSubview:[[NSView alloc] initWithFrame:NSZeroRect]];
    assert(first._cornerConfiguration != nil);

    NSBackgroundExtensionView *background =
        [[NSBackgroundExtensionView alloc] initWithFrame:NSMakeRect(0, 0, 80, 40)];
    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    background.contentView = content;
    background.widthConsumption = 0.4;
    [background layout];
    assert(isfinite(content.frame.size.width));
    assert(content.frame.size.width <= 32);
    background.clipsToBoundsToSafeArea = 1;
    background.disableBlurEffects = 1;
    [background layout];
    assert(background.disableBlurEffects);
    return 0;
}
