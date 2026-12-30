// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassEffectContainerView.h>
#import <AppKit/NSGlassEffectView.h>
#import <AppKit/NSView.h>
#include <assert.h>
#include <math.h>

int main(void)
{
    NSGlassEffectContainerView *container =
        [[NSGlassEffectContainerView alloc] initWithFrame:
            NSMakeRect(0, 0, 120, 80)];
    assert(container != nil);
    assert(container.spacing == 0.0);
    assert([container _vibrantBlendingStyleForSubtree] == 0);

    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    container.contentView = content;
    assert(container.contentView == content);
    assert(content.superview == container);
    assert(NSEqualRects(content.frame, NSMakeRect(0, 0, 120, 80)));

    NSGlassEffectView *nestedMember =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(2, 3, 8, 9)];
    [content addSubview:nestedMember];
    NSGlassEffectView *member =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(10, 10, 40, 30)];
    [container addSubview:member];
    [container _setVibrantBlendingStyleForSubtree:3];
    assert([container _vibrantBlendingStyleForSubtree] == 3);
    assert([nestedMember _vibrantBlendingStyleForSubtree] == 3);

    container.spacing = 14.0;
    assert(container.spacing == 14.0);
    container.spacing = INFINITY;
    assert(container.spacing == 0.0);
    container.spacing = NAN;
    assert(container.spacing == 0.0);
    container.spacing = -4.0;
    assert(container.spacing == 0.0);
    container.spacing = 14.0;
    container.frame = NSMakeRect(0, 0, 200, 110);
    member.frame = NSMakeRect(10, 10, 40, 30);
    [container layout];
    assert(NSEqualRects(content.frame, NSMakeRect(0, 0, 200, 110)));
    assert(member.needsLayout);
    assert(container.needsDisplay);
    assert(member.superview == container);
    // Layout invalidation includes the blend spacing and remains inside the
    // container even when a member is positioned at an edge.
    member.frame = NSMakeRect(0, 0, 12, 12);
    container.needsDisplay = NO;
    [container layout];
    assert(container.needsDisplay);
    member.frame = NSMakeRect(500, 500, 12, 12);
    container.needsDisplay = NO;
    [container layout];
    assert(!container.needsDisplay);
    member.frame = NSMakeRect(10, 10, 40, 30);

    NSGlassEffectView *lateMember =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(60, 10, 20, 20)];
    container.needsDisplay = NO;
    [container addSubview:lateMember];
    assert([lateMember _vibrantBlendingStyleForSubtree] == 3);
    assert(container.needsLayout);
    assert(container.needsDisplay);
    [lateMember removeFromSuperview];
    assert(lateMember.superview == nil);
    assert(container.needsLayout);
    assert(container.needsDisplay);

    NSView *replacement = [[NSView alloc] initWithFrame:NSZeroRect];
    container.contentView = replacement;
    assert(container.contentView == replacement);
    assert(replacement.superview == container);
    assert(content.superview == nil);
    assert(member.superview == container);

    container.contentView = nil;
    assert(container.contentView == nil);
    assert(replacement.superview == nil);
    assert(nestedMember.superview == content);
    return 0;
}
