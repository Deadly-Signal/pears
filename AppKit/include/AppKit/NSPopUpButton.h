// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSButton.h>

@class NSArray;
@class NSMenu;
@class NSMenuItem;

// Tahoe adds one 32-bit flag word at offset 640; keep this ivar after NSButton's
// seven-word layout. Menu and selection data are stored out of line.
@interface NSPopUpButton : NSButton {
@private
    struct __pbFlags {
        unsigned int needsPullsDownFromTemplate : 1;
        unsigned int RESERVED : 31;
    } _pbFlags;
}
- (instancetype)initWithFrame:(NSRect)frame;
- (instancetype)initWithFrame:(NSRect)frame pullsDown:(signed char)down;
@property (nonatomic, strong) NSMenu *menu;
@property (nonatomic) signed char pullsDown;
@property (nonatomic) signed char autoenablesItems;
@property (nonatomic) unsigned long long preferredEdge;
@property (nonatomic) unsigned long long arrowPosition;
@property (nonatomic) signed char usesItemFromMenu;
@property (nonatomic) signed char altersStateOfSelectedItem;
@property (nonatomic, readonly, copy) NSArray *itemArray;
@property (nonatomic, readonly) NSInteger numberOfItems;
@property (nonatomic, readonly) NSMenuItem *lastItem;
@property (nonatomic, readonly) NSMenuItem *selectedItem;
@property (nonatomic, readonly) NSInteger indexOfSelectedItem;
@property (nonatomic, readonly) NSInteger selectedTag;
@property (nonatomic, readonly, copy) NSArray *itemTitles;
@property (nonatomic, readonly, copy) NSString *titleOfSelectedItem;
- (NSMenuItem *)itemAtIndex:(NSInteger)index;
- (void)addItemWithTitle:(NSString *)title;
- (void)addItemsWithTitles:(NSArray *)titles;
- (void)insertItemWithTitle:(NSString *)title atIndex:(NSInteger)index;
- (void)removeAllItems;
- (void)removeItemAtIndex:(NSInteger)index;
- (void)removeItemWithTitle:(NSString *)title;
- (NSInteger)indexOfItem:(NSMenuItem *)item;
- (NSInteger)indexOfItemWithRepresentedObject:(id)object;
- (NSInteger)indexOfItemWithTag:(NSInteger)tag;
- (NSInteger)indexOfItemWithTarget:(id)target andAction:(SEL)action;
- (NSInteger)indexOfItemWithTitle:(NSString *)title;
- (NSString *)itemTitleAtIndex:(NSInteger)index;
- (NSMenuItem *)itemWithTitle:(NSString *)title;
- (void)selectItem:(NSMenuItem *)item;
- (void)selectItemAtIndex:(NSInteger)index;
- (signed char)selectItemWithTag:(NSInteger)tag;
- (void)selectItemWithTitle:(NSString *)title;
- (void)synchronizeTitleAndSelectedItem;
- (void)setAltersStateOfSelectedItem:(signed char)value;
- (void)setAutoenablesItems:(signed char)value;
- (void)setPreferredEdge:(unsigned long long)value;
- (void)setPullsDown:(signed char)value;
- (void)setUsesItemFromMenu:(signed char)value;
- (signed char)altersStateOfSelectedItem;
- (signed char)autoenablesItems;
- (unsigned long long)preferredEdge;
- (signed char)pullsDown;
- (signed char)usesItemFromMenu;
- (unsigned long long)arrowPosition;
- (void)setArrowPosition:(unsigned long long)value;
- (void)keyDown:(id)event;
- (void)performClick:(id)sender;
- (void)moveUp:(id)sender;
- (void)moveDown:(id)sender;
@end
