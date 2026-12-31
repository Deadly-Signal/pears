// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSClipView.h>
@interface _NSKeyboardFocusClipView : NSClipView
- (void)setFrameOrigin:(NSPoint)origin;
- (void)removeFromSuperview;
- (signed char)canBecomeKeyView;
@end
