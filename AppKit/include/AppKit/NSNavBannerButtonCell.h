// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSButtonCell.h>

@interface NSNavBannerButtonCell : NSButtonCell {
@private
    signed char _disabledWhenInactive;
}
@property signed char disabledWhenInactive;
- (void)_setupAttributes;
- (signed char)_acceptsFirstMouseForEvent:(id)event inView:(id)view;
- (signed char)_needRedrawOnWindowChangedKeyState;
@end
