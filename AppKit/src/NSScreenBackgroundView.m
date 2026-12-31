// SPDX-License-Identifier: MIT
#import <AppKit/NSScreenBackgroundView.h>
@implementation NSScreenBackgroundView
- (signed char)isOpaque { return YES; }
- (signed char)wantsUpdateLayer { return YES; }
// TODO: Resolve desktop wallpaper/options through the window-server service.
- (void)updateLayer { }
- (void)drawRect:(NSRect)rect { (void)rect; }
@end
