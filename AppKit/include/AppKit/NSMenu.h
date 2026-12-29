// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSArray;
@class NSMenuItem;

// A compact item-list slice with Tahoe's measured six-ivar object layout.
@interface NSMenu : NSObject {
@private
    NSMenu *_supermenu;
    NSString *_title;
    id _itemArray;
    id _extra;
    unsigned int _mFlags;
    NSString *_uiid;
}
- (instancetype)initWithTitle:(NSString *)title;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, readonly) NSArray *itemArray;
@property (nonatomic, readonly) NSInteger numberOfItems;
- (NSMenuItem *)itemAtIndex:(NSInteger)index;
- (NSInteger)indexOfItem:(NSMenuItem *)item;
- (NSInteger)indexOfItemWithRepresentedObject:(id)object;
- (NSInteger)indexOfItemWithSubmenu:(NSMenu *)submenu;
- (NSInteger)indexOfItemWithTag:(NSInteger)tag;
- (NSInteger)indexOfItemWithTarget:(id)target andAction:(SEL)action;
- (NSInteger)indexOfItemWithTitle:(NSString *)title;
- (NSMenuItem *)itemWithTitle:(NSString *)title;
- (void)addItem:(NSMenuItem *)item;
- (void)insertItem:(NSMenuItem *)item atIndex:(NSInteger)index;
- (NSMenuItem *)addItemWithTitle:(NSString *)title
                          action:(SEL)action
                   keyEquivalent:(NSString *)keyEquivalent;
- (NSMenuItem *)insertItemWithTitle:(NSString *)title
                              action:(SEL)action
                       keyEquivalent:(NSString *)keyEquivalent
                             atIndex:(NSInteger)index;
- (void)removeItem:(NSMenuItem *)item;
- (void)removeItemAtIndex:(NSInteger)index;
- (void)removeAllItems;
- (void)performActionForItemAtIndex:(NSInteger)index;
- (BOOL)performKeyEquivalent:(NSString *)keyEquivalent;
- (void)update;
@end
