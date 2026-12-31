// SPDX-License-Identifier: MIT
#import <AppKit/NSThemeFullScreenButtonCell.h>

@implementation _NSThemeFullScreenButtonCell
- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView {
    // TODO: Use the native fullscreen glyph after its WindowServer drawing
    // primitive and measured bezel metrics are available.
    [super drawWithFrame:cellFrame inView:controlView];
}
@end
