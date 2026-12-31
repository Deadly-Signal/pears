// SPDX-License-Identifier: MIT
#import <AppKit/NSScreenBackgroundView.h>
@implementation NSScreenBackgroundView
- (signed char)isOpaque { return NO; }
- (signed char)wantsUpdateLayer { return YES; }
// TODO: Resolve wallpaper and desktop options when the WindowServer workspace
// service is exported; this fallback deliberately paints no guessed image.
- (void)updateLayer { }
- (void)drawRect:(NSRect)rect { (void)rect; }
@end
