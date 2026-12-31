// SPDX-License-Identifier: MIT
#import <AppKit/NSThemeFullScreenButtonCell.h>

@implementation _NSThemeFullScreenButtonCell
- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    // TODO: Replace this state-aware fallback when WindowServer exposes the
    // fullscreen glyph and its measured bezel metrics to AppKit.
    [super drawWithFrame:cellFrame inView:controlView];
}
@end
