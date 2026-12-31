// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>

// NSGlassEffectContainerView is new in macOS 26 (Tahoe). It groups nearby
// glass effect views so their materials blend smoothly across shared
// regions. This clean-room reimplementation mirrors the Tahoe class surface
// and preserves the Tahoe ivar order and offsets (0x218 onward).
@interface NSGlassEffectContainerView : NSView {
@private
    double _smoothness;                    // 0x218
    id _components;                        // 0x220
    id _effectsViewConstraints;            // 0x228
    id _effectsView;                       // 0x230
    id _contentViewConstraints;            // 0x238
    id _contentView;                       // 0x240
}
- (instancetype)initWithFrame:(NSRect)frame;

// Public macOS 26 surface.
@property (nonatomic) double spacing;
@property (nonatomic, strong) NSView *contentView;

// Tahoe's blending style resolves through the inherited NSView vibrancy
// state; expose it as methods rather than a colliding property.
- (unsigned long long)_vibrantBlendingStyleForSubtree;
- (void)_setVibrantBlendingStyleForSubtree:(unsigned long long)subtree;
@end
