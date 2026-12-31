// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSWindow.h>

@class NSComboBoxCell;

@interface NSComboBoxWindow : NSWindow {
@private
    NSComboBoxCell *_comboBoxCell;
    NSWindow *_attachedToParent;
}
- (instancetype)initWithContentRect:(NSRect)rect comboBoxCell:(NSComboBoxCell *)cell;
- (signed char)worksWhenModal;
- (signed char)canBecomeKeyWindow;
- (signed char)canBecomeVisibleWithoutLogin;
- (signed char)hasShadow;
- (unsigned long long)shadowOptions;
- (void)_attachToParentWindow;
- (void)_detachFromParentWindow;
- (void)_commonAwake;
- (void)setShownAboveComboBox:(signed char)shown;
@end
