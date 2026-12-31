// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSWindow.h>
@interface NSTextViewCompletionWindow : NSWindow
- (BOOL)accessibilityIsChildOfApp;
- (BOOL)accessibilityIsIgnored;
- (id)accessibilityParentAttribute;
- (BOOL)canBecomeVisibleWithoutLogin;
@end
