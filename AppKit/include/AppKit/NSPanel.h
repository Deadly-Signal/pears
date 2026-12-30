// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSWindow.h>

// NSPanel's selected state API. Tahoe stores these values without adding
// instance ivars to the NSWindow-sized object layout.
@interface NSPanel : NSWindow
// HUD windows require utility-window style and support only a restricted set
// of window style bits.
+ (NSWindowStyleMask)_validateStyleMask:(NSWindowStyleMask)mask;
+ (BOOL)performKeyEquivalent:(NSEvent *)event;
@property (nonatomic, getter=isFloatingPanel) BOOL floatingPanel;
@property (nonatomic) BOOL becomesKeyOnlyIfNeeded;
@property (nonatomic) BOOL worksWhenModal;
- (void)resignKeyWindow;
@end
