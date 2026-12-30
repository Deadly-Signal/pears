// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSButton.h>

@class NSStatusBar;
@class NSStatusItem;
@class NSImage;
@class NSAttributedString;

@interface NSStatusBarButton : NSButton
- (instancetype)initWithFrame:(NSRect)frame inStatusBar:(NSStatusBar *)statusBar;
@property (nonatomic) signed char appearsDisabled;
@property (nonatomic) SEL doubleAction;
@property (nonatomic, strong) NSMenu *statusMenu;
@property (nonatomic, strong) NSMenu *menu;
@property (nonatomic, strong) NSImage *alternateImage;
- (void)setTitle:(NSString *)title;
- (void)setAttributedTitle:(NSAttributedString *)title;
@end
