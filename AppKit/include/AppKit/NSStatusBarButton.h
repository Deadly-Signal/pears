// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSButton.h>

@class NSStatusBar;
@class NSStatusItem;

@interface NSStatusBarButton : NSButton
- (instancetype)initWithFrame:(NSRect)frame inStatusBar:(NSStatusBar *)statusBar;
@property (nonatomic) signed char appearsDisabled;
@end
