// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassEffectView.h>
#import <AppKit/NSGlassEffectContainerView.h>
#import <AppKit/NSView.h>
#include <assert.h>

int main(void)
{
    NSGlassEffectView *glass =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(0, 0, 80, 50)];
    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    glass.contentView = content;
    [glass layout];
    assert(content.superview == glass);
    assert(NSEqualSizes(content.frame.size, glass.bounds.size));
    glass.clipsToBounds = YES;
    assert(glass.clipsToBounds);
    glass.cornerRadius = 18;
    [glass setFrameSize:NSMakeSize(24, 16)];
    assert(glass._cornerConfiguration != nil);

    NSGlassEffectContainerView *container =
        [[NSGlassEffectContainerView alloc] initWithFrame:
            NSMakeRect(0, 0, 120, 70)];
    NSView *host = [[NSView alloc] initWithFrame:NSZeroRect];
    container.contentView = host;
    NSGlassEffectView *member =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(8, 9, 30, 20)];
    [host addSubview:member];
    [container _setVibrantBlendingStyleForSubtree:7];
    [container layout];
    assert(NSEqualSizes(host.frame.size, container.bounds.size));
    assert(member._enclosingGlassEffectContainerView == container);
    assert(member._vibrantBlendingStyleForSubtree == 7);

    NSView *replacement = [[NSView alloc] initWithFrame:NSZeroRect];
    container.contentView = replacement;
    [container layout];
    assert(replacement.superview == container);
    assert(host.superview == nil);
    return 0;
}
