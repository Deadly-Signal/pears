// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSToolbar.h>

@class NSMenu;

@interface NSMenuToolbarItem : NSToolbarItem {
@private
    NSMenu *_menu;
    signed char _showsIndicator;
    NSView *_control;
    // Clang rejects duplicate inherited ivar names, so these shadow Tahoe's
    // NSToolbarItem _image/_title slots at the same offsets under private
    // spellings; offsets and sizes remain ABI-identical.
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
