// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSButtonCell.h>

@interface _NSThemeFullScreenButtonCell : NSButtonCell
- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView;
@end
