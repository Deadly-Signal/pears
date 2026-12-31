// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarSeparator.h>

@implementation _NSToolbarSeparator
- (void)setInPalette:(signed char)value { _inPalette = value; [self setNeedsDisplay:YES]; }
@end
