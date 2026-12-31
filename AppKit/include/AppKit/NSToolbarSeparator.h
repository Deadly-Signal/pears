// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>

@interface _NSToolbarSeparator : NSView {
@private
    signed char _inPalette;
}
- (void)setInPalette:(signed char)palette;
@end
