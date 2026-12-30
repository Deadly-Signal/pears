// SPDX-License-Identifier: MIT
#import <AppKit/NSVisualEffectView.h>
#import <AppKit/NSGlassEffectView.h>
#import <AppKit/NSGlassEffectContainerView.h>
#import <AppKit/NSBackgroundExtensionView.h>

int main(void)
{
    NSVisualEffectView *visual =
        [[NSVisualEffectView alloc] initWithFrame:NSMakeRect(0, 0, 80, 40)];
    if ([visual _currentFillColor] == nil)
        return 1;
    if (visual.materialCornerRadius == 0 &&
        [visual _effectiveMaskImage] == nil)
        return 2;

    NSGlassEffectView *glass =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(0, 0, 60, 30)];
    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    glass.contentView = content;
    glass.cornerRadius = 14;
    glass.tintColor = [NSColor redColor];
    glass.style = 2;
    [glass layout];
    if (!NSEqualSizes(content.frame.size, glass.bounds.size) ||
        glass.cornerRadius != 14)
        return 3;

    NSGlassEffectContainerView *container =
        [[NSGlassEffectContainerView alloc] initWithFrame:
            NSMakeRect(0, 0, 120, 60)];
    container.contentView = [[NSView alloc] initWithFrame:NSZeroRect];
    [container.contentView addSubview:glass];
    container.spacing = 8;
    [container layout];
    if (!NSEqualSizes(container.contentView.frame.size, container.bounds.size) ||
        glass._enclosingGlassEffectContainerView != container)
        return 4;

    NSBackgroundExtensionView *background =
        [[NSBackgroundExtensionView alloc] initWithFrame:
            NSMakeRect(0, 0, 100, 50)];
    NSObject *token = [[NSObject alloc] init];
    background.observationToken = token;
    background.widthConsumption = 0.5;
    [background observeValueForKeyPath:@"frame" ofObject:token change:nil
                                context:NULL];
    if (background.observationToken != token ||
        background.widthConsumption != 0.5)
        return 5;
    return 0;
}
