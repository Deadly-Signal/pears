// SPDX-License-Identifier: MIT
#import <AppKit/NSThemeFullScreenButtonCell.h>

@implementation _NSThemeFullScreenButtonCell
- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    // The inherited button rendering provides a visible, state-aware fallback.
    // TODO: Replace inherited button drawing with the WindowServer fullscreen
    // glyph and bezel metrics when that asset/metrics interface is available.
    [super drawWithFrame:cellFrame inView:controlView];
}
@end
