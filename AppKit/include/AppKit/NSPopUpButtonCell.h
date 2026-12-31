// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSMenuItemCell.h>

@class NSArray, NSMenu, NSMenuItem;

@interface NSPopUpButtonCell : NSMenuItemCell {
@private
    NSMenu *_popUpMenu;
    int _selectedIndex;
    struct {
        unsigned int pullsDown : 1;
        unsigned int preferredEdge : 3;
        unsigned int menuIsAttached : 1;
        unsigned int usesItemFromMenu : 1;
        unsigned int altersStateOfSelectedItem : 1;
        unsigned int decoding : 1;
        unsigned int arrowPosition : 2;
        unsigned int drawing : 1;
        unsigned int menuShouldBeUniquedAgainstMain : 1;
        unsigned int reserved : 20;
    } _pbcFlags;
    id _popupReserved;
    long long _sizingBehavior;
    unsigned int _matchMenuItemImageSizeToPopUp : 1;
    unsigned int _shouldAnimateImageUpdates : 1;
    unsigned int _reservedFlags : 30;
    id _delegate;
}
- (instancetype)initTextCell:(NSString *)string pullsDown:(signed char)pullsDown;
- (NSMenu *)menu;
- (void)setMenu:(NSMenu *)menu;
- (NSInteger)numberOfItems;
- (NSArray *)itemArray;
- (NSMenuItem *)itemAtIndex:(NSInteger)index;
- (NSInteger)indexOfSelectedItem;
- (NSMenuItem *)selectedItem;
- (NSString *)titleOfSelectedItem;
- (signed char)pullsDown;
- (void)setPullsDown:(signed char)value;
- (unsigned long long)preferredEdge;
- (void)setPreferredEdge:(unsigned long long)value;
- (unsigned long long)arrowPosition;
- (void)setArrowPosition:(unsigned long long)value;
- (void)selectItemAtIndex:(NSInteger)index;
- (void)synchronizeTitleAndSelectedItem;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
@end
