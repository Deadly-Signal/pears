// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSButton.h>
@protocol NSWindowSharingSessionHostButtonDelegate;
@interface NSWindowSharingSessionHostButton : NSButton
@property (weak) NSObject<NSWindowSharingSessionHostButtonDelegate> *delegate;
@property BOOL acceptsHover;
@property BOOL recordingStyle;
- (id)accessibilityTitle;
- (void)closeMenu;
@end
