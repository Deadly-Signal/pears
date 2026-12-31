// SPDX-License-Identifier: MIT
#import <AppKit/NSTextViewCompletionWindow.h>
@implementation NSTextViewCompletionWindow
- (BOOL)accessibilityIsChildOfApp { return NO; }
- (BOOL)accessibilityIsIgnored { return YES; }
- (id)accessibilityParentAttribute { return nil; }
- (BOOL)canBecomeVisibleWithoutLogin { return YES; }
@end
