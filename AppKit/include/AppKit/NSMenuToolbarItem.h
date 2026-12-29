// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSToolbar.h>

@class NSMenu;

@interface NSMenuToolbarItem : NSToolbarItem {
@private
    NSMenu *_menu;
    signed char _showsIndicator;
    NSView *_control;
    NSImage *_menuItemImage;
    NSString *_menuItemTitle;
    id _target;
    SEL _action;
}
@property (nonatomic, retain) NSMenu *menu;
@property (nonatomic) signed char showsIndicator;
- (id)menuFormRepresentation;
- (id)_imageToDisplay;
- (signed char)_isCustomItemType;
- (signed char)_validatesWithoutPrimaryAction;
@end
