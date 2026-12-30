// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>

@class NSGlassEffectContainerView;

// NSGlassEffectView is new in macOS 26 (Tahoe). It renders a translucent
// glass material behind its content view with configurable tinting and
// corner radii. This clean-room reimplementation mirrors the Tahoe class
// surface and preserves the Tahoe ivar order and offsets (0x218 onward).
@interface NSGlassEffectView : NSView {
@private
    long long _variant;                    // 0x218
    id _subvariant;                        // 0x220
    long long _interactionState;           // 0x228
    long long _subduedState;               // 0x230
    long long _scrimState;                 // 0x238
    long long _contentLensing;             // 0x240
    long long _adaptiveAppearance;         // 0x248
    signed char _useReducedShadowRadius;   // 0x250
    // Tahoe stores a 16-byte group identifier region; the observed layout
    // places the next ivar at 0x268, so this must occupy 16 bytes.
    struct PearsGlassGroupIdentifier {
        id object;
        void *reserved;
    } _groupIdentifier;                    // 0x258
    NSColor *_tintColor;                   // 0x268
    double _actualCornerRadius;            // 0x270
    // Tahoe names this ivar `__path` (0x278); the `_-prefixed property
    // dispatches dynamically to keep autosynthesis off.
    void *__path;                          // 0x278
    NSArray *_contentViewConstraints;      // 0x280
    NSView *_contentView;                  // 0x288
    NSView *_contentHolderView;            // 0x290
    NSView *_effectsViewIfExists;          // 0x298
    NSGlassEffectContainerView *_enclosingGlassEffectContainerView; // 0x2a0
    long long _disableEmbeddingCount;      // 0x2a8
    void *_swiftStorage;                   // 0x2b0
}
- (instancetype)initWithFrame:(NSRect)frame;

// Public macOS 26 surface.
@property (nonatomic) double cornerRadius;
@property (nonatomic, readonly) id _cornerConfiguration;
@property (nonatomic, strong) NSColor *tintColor;
@property (nonatomic, strong) NSView *contentView;
@property (nonatomic) BOOL clipsToBounds;

// Private Tahoe surface.
@property (nonatomic) long long style;
@property (nonatomic) long long _variant;
@property (nonatomic, copy) NSString *_subvariant;
@property (nonatomic, copy) NSString *_groupIdentifier;
@property (nonatomic) long long _interactionState;
@property (nonatomic) long long _subduedState;
@property (nonatomic) long long _scrimState;
@property (nonatomic) long long _contentLensing;
@property (nonatomic) long long _adaptiveAppearance;
@property (nonatomic) BOOL _useReducedShadowRadius;
@property (nonatomic) void *_path;
@property (nonatomic, readonly) long long _disableEmbeddingCount;
@property (nonatomic, readonly) NSGlassEffectContainerView
    *_enclosingGlassEffectContainerView;
- (long long)_scrollPocketElementStyle;

- (void)_incrementDisableEmbedding;
- (void)_decrementDisableEmbedding;
- (void)_setPath:(void *)path;
// Tahoe's blending style resolves through the inherited NSView vibrancy
// state; expose it as methods rather than a colliding property.
- (unsigned long long)_vibrantBlendingStyleForSubtree;
- (void)_setVibrantBlendingStyleForSubtree:(unsigned long long)subtree;
@end
