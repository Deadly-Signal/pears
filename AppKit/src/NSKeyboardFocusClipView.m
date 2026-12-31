// SPDX-License-Identifier: MIT
#import <AppKit/NSKeyboardFocusClipView.h>
@implementation _NSKeyboardFocusClipView
- (void)setFrameOrigin:(NSPoint)origin { [super setFrameOrigin:origin]; }
- (void)removeFromSuperview { [super removeFromSuperview]; }
- (signed char)canBecomeKeyView { return 0; }
@end
