// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSWindow.h>

// NSPanel's selected state API. Tahoe stores these values without adding
// instance ivars to the NSWindow-sized object layout.
@interface NSPanel : NSWindow
@property (nonatomic, getter=isFloatingPanel) BOOL floatingPanel;
@property (nonatomic) BOOL becomesKeyOnlyIfNeeded;
@property (nonatomic) BOOL worksWhenModal;
- (void)resignKeyWindow;
@end
