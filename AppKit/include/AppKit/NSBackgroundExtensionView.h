// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSObject.h>

// NSBackgroundExtensionView is new in macOS 26 (Tahoe). It renders an
// extended background that can reach beyond its frame edges and can place
// its content view automatically inside the background. This clean-room
// reimplementation mirrors the Tahoe class surface and preserves the Tahoe
// ivar order and offsets (0x218 onward).
@interface NSBackgroundExtensionView : NSView {
@private
    // Tahoe stores a 32-byte observation token region; the observed layout
    // places the next ivar at 0x238, so this must occupy 32 bytes.
    struct PearsBackgroundObservationToken {
        id object;
        void *reserved[3];
    } observationToken;                    // 0x218
    NSView *contentView;                   // 0x238
    signed char _disableBlurEffects;       // 0x240
    signed char automaticallyPlacesContentView; // 0x241
    NSView *effectsView;                   // 0x248
}
- (instancetype)initWithFrame:(NSRect)frame;

// Public macOS 26 surface.
@property (nonatomic) signed char disableBlurEffects;
// Tahoe's private safe-area clipping state is not part of the public
// declaration; the class implementation owns this API for compatible clients.
@property (nonatomic) signed char clipsToBoundsToSafeArea;
@property (nonatomic) signed char automaticallyPlacesContentView;
// Additional fraction of available width reserved for automatically placed
// content. Defaults to 1; values are normalized to the inclusive range [0, 1].
// TODO: This clean-room extension is not part of Tahoe's exported class surface.
@property (nonatomic) double widthConsumption;
// Tahoe exposes disableAutomaticLayout as the inverse of
// automaticallyPlacesContentView.
@property (nonatomic) signed char disableAutomaticLayout;
@property (nonatomic, copy) id observationToken;
@property (nonatomic, retain) NSView *contentView;

- (void)updateEffectsView;
- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary *)change
                       context:(void *)context;
@end
