// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSMenu.h>

@class NSAppearance, NSView;
@class NSMutableArray;

@interface NSCarbonMenuImpl : NSObject {
@private
    NSMenu *_menu;
    void *_initialMenuRef;
    void *_principalMenuRef;
    void *_menuEventHandler;
    NSMutableArray *_checkoutTokens;
    long long customTextDrawingClientCount;
    long long customContentDrawingClientCount;
    long long customViewClientCount;
    unsigned long long currentMenuUpdateFlags;
    id _extraVars;
    NSMenuItem *lastHighlightedItem;
    struct {
        unsigned int menuRefHasEverExisted:1;
        unsigned int menuRefCheckedOutForMainMenu:1;
        unsigned int menuRefCheckedOutAsSubmenu:1;
        unsigned int eventsPopulate:1;
        unsigned int eventsUpdateStatus:1;
        unsigned int eventsCommandProcess:1;
        unsigned int eventsOpen:1;
        unsigned int eventsClosed:1;
        unsigned int eventsAX:1;
        unsigned int eventsDrawText:1;
        unsigned int eventsDrawContent:1;
        unsigned int eventsMatchKey:1;
        unsigned int populateReasonTokens:4;
        unsigned int isOpen:1;
        unsigned int RESERVED:15;
    } _mFlags;
}
- (instancetype)initWithMenu:(NSMenu *)menu;
- (NSMenu *)menu;
- (void)setMenu:(NSMenu *)menu;
- (id)targetedItem;
- (NSView *)_presentingView;
- (unsigned long long)_currentMenuUpdateFlags;
- (void)_setCurrentMenuUpdateFlags:(unsigned long long)flags;
- (void)highlightItemAtIndex:(long long)index;
- (void)performActionWithHighlightingForItemAtIndex:(long long)index
                                     invocationType:(unsigned long long)type;
- (void)performMenuAction:(SEL)action withTarget:(id)target;
- (void)popUpMenu:(NSMenu *)menu atLocation:(NSPoint)location width:(double)width
          forView:(NSView *)view withSelectedItem:(long long)item withFont:(id)font;
- (void)setupCarbonMenuBar;
- (void)setAsMainCarbonMenuBar;
- (void)clearAsMainCarbonMenuBar;
- (signed char)_carbonMenuHasBeenInstantiatedAndPopulated;
- (signed char)_isLinkedToShortcut;
- (id)menuAppearance;
- (void)setMenuAppearance:(NSAppearance *)appearance;
@end
