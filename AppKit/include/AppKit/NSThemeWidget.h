// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSButton.h>

@interface _NSThemeWidget : NSButton {
@private
    id _eventMonitor;
    unsigned int _ignoreRentry : 1;
    unsigned int _didSetTranslatesAutoresizingMask : 1;
}
- (instancetype)initWithButtonID:(long long)buttonID;
- (void)update;
@end
