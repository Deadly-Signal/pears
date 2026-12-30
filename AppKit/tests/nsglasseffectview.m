// SPDX-License-Identifier: MIT
#import <AppKit/NSGlassEffectView.h>
#import <AppKit/NSGlassEffectContainerView.h>
#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSString.h>
#include <assert.h>

int main(void)
{
    NSGlassEffectView *glass =
        [[NSGlassEffectView alloc] initWithFrame:NSMakeRect(0, 0, 100, 50)];
    assert(glass != nil);

    // Defaults.
    assert(glass.cornerRadius == 0.0);
    assert(glass.tintColor == nil);
    assert(glass.contentView == nil);
    assert(glass.style == 0);
    assert(glass._variant == 0);
    assert(glass._interactionState == 0);
    assert(glass._disableEmbeddingCount == 0);
    assert(glass._enclosingGlassEffectContainerView == nil);
    assert(glass._scrollPocketElementStyle == 1);

    // Corner radius is clamped to zero and propagates redraw.
    glass.cornerRadius = 12.0;
    assert(glass.cornerRadius == 12.0);
    glass.cornerRadius = -4.0;
    assert(glass.cornerRadius == 0.0);
    // Derived corner configuration is non-null and follows radius updates.
    id zeroRadiusConfiguration = glass._cornerConfiguration;
    assert(zeroRadiusConfiguration != nil);
    glass.cornerRadius = 9.0;
    id roundedConfiguration = glass._cornerConfiguration;
    assert(roundedConfiguration != nil);
    assert(roundedConfiguration != zeroRadiusConfiguration);
    // A fixed radius resolves no larger than half the shorter glass edge.
    glass.frame = NSMakeRect(0, 0, 10, 6);
    glass.cornerRadius = 20.0;
    id boundedConfiguration = glass._cornerConfiguration;
    assert(boundedConfiguration != roundedConfiguration);
    // The effective radius changes with bounds even when the requested radius
    // remains fixed, and becomes the requested value again as space grows.
    glass.frame = NSMakeRect(0, 0, 40, 30);
    id expandedConfiguration = glass._cornerConfiguration;
    assert(expandedConfiguration != boundedConfiguration);
    glass.frame = NSMakeRect(0, 0, 10, 6);
    assert(glass._cornerConfiguration != expandedConfiguration);

    // Tint and content view lifecycle.
    NSColor *tint = [NSColor redColor];
    glass.tintColor = tint;
    assert(glass.tintColor == tint);
    // Equal colors are a no-op even when represented by another object.
    NSColor *equalTint = [NSColor redColor];
    glass.tintColor = equalTint;
    assert(glass.tintColor == tint);
    glass.tintColor = nil;
    assert(glass.tintColor == nil);
    glass.tintColor = tint;

    NSView *content = [[NSView alloc] initWithFrame:NSZeroRect];
    glass.contentView = content;
    assert(glass.contentView == content);
    assert(content.superview == glass);
    // The content view fills the glass surface.
    assert(content.frame.origin.x == 0 && content.frame.origin.y == 0);
    assert(content.frame.size.width == 100 && content.frame.size.height == 50);

    // Replacement swaps the content and reparents it.
    NSView *replacement = [[NSView alloc] initWithFrame:NSZeroRect];
    glass.contentView = replacement;
    assert(glass.contentView == replacement);
    assert(replacement.superview == glass);
    assert(content.superview == nil);

    // Style and private state.
    glass.style = 2;
    assert(glass.style == 2 && glass._variant == 2);
    glass._subvariant = @"sub";
    assert([glass._subvariant isEqualToString:@"sub"]);
    glass._groupIdentifier = @"group";
    assert([glass._groupIdentifier isEqualToString:@"group"]);
    glass._interactionState = 1;
    glass._subduedState = 2;
    glass._scrimState = 3;
    glass._contentLensing = 4;
    glass._adaptiveAppearance = 5;
    glass._useReducedShadowRadius = YES;
    assert(glass._interactionState == 1 && glass._subduedState == 2);
    assert(glass._scrimState == 3 && glass._contentLensing == 4);
    assert(glass._adaptiveAppearance == 5 && glass._useReducedShadowRadius);
    [glass _setPath:NULL];
    assert(glass._path == NULL);
    assert(glass._vibrantBlendingStyleForSubtree == 0);
    [glass _setVibrantBlendingStyleForSubtree:7];
    assert(glass._vibrantBlendingStyleForSubtree == 7);
    [glass _setVibrantBlendingStyleForSubtree:0];
    assert(glass._vibrantBlendingStyleForSubtree == 0);

    // Disable-embedding counting with the sticky negative sentinel.
    [glass _incrementDisableEmbedding];
    assert(glass._disableEmbeddingCount == 2);
    [glass _decrementDisableEmbedding];
    assert(glass._disableEmbeddingCount == 1);
    [glass _decrementDisableEmbedding];
    assert(glass._disableEmbeddingCount == 0);
    [glass _decrementDisableEmbedding];
    assert(glass._disableEmbeddingCount == 0);

    // Layout keeps the content view filling the bounds.
    glass.frame = NSMakeRect(0, 0, 200, 80);
    // Geometry mutations pin content immediately, without waiting for layout.
    assert(replacement.frame.size.width == 200 &&
           replacement.frame.size.height == 80);
    [glass setBounds:NSMakeRect(3, 4, 180, 70)];
    assert(replacement.frame.origin.x == 3 && replacement.frame.origin.y == 4);
    assert(replacement.frame.size.width == 180 &&
           replacement.frame.size.height == 70);
    [glass layout];
    assert(replacement.frame.origin.x == 3 && replacement.frame.origin.y == 4);
    assert(replacement.frame.size.width == 180 &&
           replacement.frame.size.height == 70);

    // Container: spacing clamps and content lifecycle matches the surface.
    NSGlassEffectContainerView *container =
        [[NSGlassEffectContainerView alloc] initWithFrame:NSMakeRect(0, 0, 200,
                                                                         100)];
    assert(container.spacing == 0.0);
    container.spacing = 8.0;
    assert(container.spacing == 8.0);
    container.spacing = -1.0;
    assert(container.spacing == 0.0);

    NSView *containerContent = [[NSView alloc] initWithFrame:NSZeroRect];
    container.contentView = containerContent;
    assert(container.contentView == containerContent);
    assert(containerContent.superview == container);
    glass._groupIdentifier = @"shared";
    [containerContent addSubview:glass];
    [container layout];
    assert(glass._enclosingGlassEffectContainerView == container);
    [container _setVibrantBlendingStyleForSubtree:3];
    assert(glass._vibrantBlendingStyleForSubtree == 3);
    [container _setVibrantBlendingStyleForSubtree:0];
    assert(glass._vibrantBlendingStyleForSubtree == 0);
    // The group index is attached to its active enclosing container and
    // identifier replacement removes old membership before registering anew.
    glass._groupIdentifier = @"replacement";
    assert([glass._groupIdentifier isEqualToString:@"replacement"]);
    [container layout];
    assert(containerContent.frame.size.width == 200 &&
           containerContent.frame.size.height == 100);
    [glass removeFromSuperview];
    assert(glass._enclosingGlassEffectContainerView == nil);

    return 0;
}
