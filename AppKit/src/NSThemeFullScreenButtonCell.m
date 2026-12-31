// SPDX-License-Identifier: MIT
#import <AppKit/NSThemeFullScreenButtonCell.h>

@implementation _NSThemeFullScreenButtonCell
- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    // TODO: Replace this fallback when WindowServer exposes the fullscreen
    // glyph and Tahoe's measured bezel metrics to AppKit.
    [super drawWithFrame:cellFrame inView:controlView];
}
@end
