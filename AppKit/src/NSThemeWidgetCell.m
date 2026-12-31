// SPDX-License-Identifier: MIT
#import <AppKit/NSThemeWidgetCell.h>

@implementation _NSThemeWidgetCell
- (BOOL)temporarilyDisabled { return _temporarilyDisabled; }
- (void)setTemporarilyDisabled:(BOOL)value { _temporarilyDisabled = value; [self update]; }
- (BOOL)canBeEnabled { return _canBeEnabled; }
- (void)setCanBeEnabled:(BOOL)value { _canBeEnabled = value; [self update]; }
- (BOOL)isObscured { return _isObscured; }
- (void)setObscured:(BOOL)value { _isObscured = value; [self update]; }
- (long long)buttonID { return _buttonID; }
- (void)setButtonID:(long long)value { _buttonID = value; [self update]; }
- (BOOL)isEnabled { return !self.temporarilyDisabled && [super isEnabled]; }
- (void)update { [[self controlView] setNeedsDisplay:YES]; }
@end
