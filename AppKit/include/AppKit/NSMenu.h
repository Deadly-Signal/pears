// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSGeometry.h>

@class NSArray;
@class NSMenu;
@class NSMenuItem;
@class NSEvent;

@protocol NSMenuDelegate <NSObject>
@optional
- (void)menuNeedsUpdate:(NSMenu *)menu;
- (void)menuWillOpen:(NSMenu *)menu;
- (void)menuDidClose:(NSMenu *)menu;
- (void)menu:(NSMenu *)menu willHighlightItem:(NSMenuItem *)item;
- (NSInteger)numberOfItemsInMenu:(NSMenu *)menu;
- (signed char)menu:(NSMenu *)menu updateItem:(NSMenuItem *)item
           atIndex:(NSInteger)index shouldCancel:(signed char)shouldCancel;
- (signed char)menuHasKeyEquivalent:(NSString *)keyEquivalent
                           forEvent:(id)event
                             target:(id *)target
                             action:(SEL *)action;
@end

// A compact item-list slice with Tahoe's measured six-ivar object layout.
@interface NSMenu : NSObject {
@private
    __unsafe_unretained NSMenu *_supermenu;
    NSString *_title;
    id _itemArray;
    id _extra;
    struct __mFlags {
        unsigned int noAutoenable:1;
        unsigned int inMain:1;
        unsigned int internalPerformAction:1;
        unsigned int actionInvocationType:3;
        unsigned int condenseSeparators:1;
        unsigned int disabled:1;
        unsigned int ownedByPopUp:1;
        unsigned int delegateNeedsUpdate:1;
        unsigned int delegateUpdateItem:1;
        unsigned int delegateHasKeyEquiv:1;
        unsigned int delegateHasAltKeyEquiv:1;
        unsigned int excludeMarkColumn:1;
        unsigned int isContextualMenu:1;
        unsigned int cmPluginMode:2;
        unsigned int invertedCMPluginTypes:2;
        unsigned int allowsDifferentSelection:1;
        unsigned int noTopPadding:1;
        unsigned int noBottomPadding:1;
        unsigned int hasNCStyle:1;
        unsigned int usesUserKeyEquivalents:1;
        unsigned int shouldSuppressNextPopulateCall:1;
        unsigned int shouldSuppressSimulatedOpenClose:1;
        unsigned int shouldSuppressSelectedChildrenChanged:1;
        unsigned int automaticallyInsertsWritingToolsItems:1;
        unsigned int RESERVED:4;
    } _mFlags;
    NSString *_uiid;
}
+ (void)popUpContextMenu:(NSMenu *)menu withEvent:(NSEvent *)event
                 forView:(id)view;
- (instancetype)initWithTitle:(NSString *)title;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, assign) NSMenu *supermenu;
@property (nonatomic, copy) NSArray *itemArray;
@property (nonatomic, readonly) NSInteger numberOfItems;
@property (nonatomic, readonly) NSSize size;
@property (nonatomic, weak) id<NSMenuDelegate> delegate;
@property (nonatomic) signed char autoenablesItems;
@property (nonatomic, readonly, weak) NSMenuItem *highlightedItem;
@property (nonatomic) double minimumWidth;
// Highlights a live, enabled item, or clears the selection with nil. Changing
// the selection cancels pending and currently open submenu tracking.
- (void)highlightItem:(NSMenuItem *)item;
- (NSMenuItem *)itemAtIndex:(NSInteger)index;
- (NSInteger)indexOfItem:(NSMenuItem *)item;
- (NSInteger)indexOfItemWithRepresentedObject:(id)object;
- (NSInteger)indexOfItemWithSubmenu:(NSMenu *)submenu;
- (NSInteger)indexOfItemWithTag:(NSInteger)tag;
- (NSInteger)indexOfItemWithTarget:(id)target andAction:(SEL)action;
- (NSInteger)indexOfItemWithTitle:(NSString *)title;
- (NSMenuItem *)itemWithTitle:(NSString *)title;
- (void)addItem:(NSMenuItem *)item;
// Inserts at an existing index or exactly at numberOfItems. A same-menu move
// to the old end index appends the item; invalid indexes preserve membership.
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
- (BOOL)popUpMenuPositioningItem:(NSMenuItem *)item
                      atLocation:(NSPoint)location
                          inView:(id)view;
// Presents a context menu at the event location in the supplied view.
- (void)popUpContextMenuWithEvent:(NSEvent *)event forView:(id)view;
// Closes this popup and any submenu popup opened from its highlighted item.
- (void)cancelTracking;
- (BOOL)performKeyEquivalent:(id)event;
- (void)update;
@end
