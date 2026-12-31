// SPDX-License-Identifier: MIT
#import <AppKit/NSThemeFullScreenButtonCell.h>

@implementation _NSThemeFullScreenButtonCell
- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    // The inherited button rendering provides a visible, state-aware fallback.
    // TODO: Add the WindowServer-provided fullscreen glyph and bezel metrics.
    [super drawWithFrame:cellFrame inView:controlView];
}
@end
