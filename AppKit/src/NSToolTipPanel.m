// SPDX-License-Identifier: MIT
#import <AppKit/NSToolTipPanel.h>

@implementation NSToolTipPanel
@synthesize toolTipString = _toolTipString;
- (signed char)canBecomeVisibleWithoutLogin { return 1; }
- (signed char)hasShadow { return 1; }
- (signed char)ignoresMouseEvents { return 1; }
- (unsigned long long)shadowOptions { return 0; }
- (void)_setLevelToShowAboveWindow:(id)window {
    if (window && [window respondsToSelector:@selector(level)]) [self setLevel:[window level] + 1];
}
- (NSArray *)accessibilityAttributeNames { return [NSArray array]; }
- (signed char)accessibilityIsTitleAttributeSettable { return 0; }
- (id)accessibilityRoleAttribute { return @"AXWindow"; }
- (id)accessibilityTitleAttribute { return _toolTipString ?: @""; }
- (void)accessibilityPostNotification:(id)notification { (void)notification; }
@end
