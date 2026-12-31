// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSButtonCell.h>

@interface _NSThemeWidgetCell : NSButtonCell {
@private
    long long _buttonID;
    unsigned int _isObscured : 1;
    unsigned int _temporarilyDisabled : 1;
    unsigned int _canBeEnabled : 1;
}
@property (nonatomic) BOOL temporarilyDisabled;
@property (nonatomic) BOOL canBeEnabled;
@property (nonatomic, getter=isObscured) BOOL obscured;
@property (nonatomic) long long buttonID;
- (void)update;
@end
