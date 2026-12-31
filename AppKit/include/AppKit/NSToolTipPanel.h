// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSPanel.h>
@interface NSToolTipPanel : NSPanel {
@private
    NSString *_toolTipString;
}
@property(retain, nonatomic) NSString *toolTipString;
- (void)_setLevelToShowAboveWindow:(id)window;
@end
