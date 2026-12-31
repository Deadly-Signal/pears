// SPDX-License-Identifier: MIT
#import <AppKit/NSCarbonMenuImpl.h>
#import <AppKit/NSMenuItem.h>
#import <Foundation/NSMutableArray.h>
#import <objc/message.h>

@implementation NSCarbonMenuImpl

- (instancetype)initWithMenu:(NSMenu *)menu
{
    self = [super init];
    if (self != nil) {
        _menu = menu;
        _checkoutTokens = [[NSMutableArray alloc] init];
    }
    return self;
}

- (NSMenu *)menu { return _menu; }
- (void)setMenu:(NSMenu *)menu { _menu = menu; }
- (id)targetedItem { return lastHighlightedItem; }
- (NSView *)_presentingView { return nil; }
- (unsigned long long)_currentMenuUpdateFlags { return currentMenuUpdateFlags; }
- (void)_setCurrentMenuUpdateFlags:(unsigned long long)flags { currentMenuUpdateFlags = flags; }

- (void)highlightItemAtIndex:(long long)index
{
    lastHighlightedItem = (index >= 0 && index < _menu.numberOfItems)
        ? [_menu itemAtIndex:index] : nil;
    if (lastHighlightedItem != nil)
        [_menu highlightItem:lastHighlightedItem];
}

- (void)performActionWithHighlightingForItemAtIndex:(long long)index
                                     invocationType:(unsigned long long)type
{
    (void)type;
    [self highlightItemAtIndex:index];
    if (index >= 0 && index < _menu.numberOfItems)
        [_menu performActionForItemAtIndex:index];
}

- (void)performMenuAction:(SEL)action withTarget:(id)target
{
    if (target != nil && action != NULL && [target respondsToSelector:action])
        ((void (*)(id, SEL, id))objc_msgSend)(target, action, _menu);
}

- (void)popUpMenu:(NSMenu *)menu atLocation:(NSPoint)location width:(double)width
          forView:(NSView *)view withSelectedItem:(long long)item withFont:(id)font
{
    (void)location;
    (void)width;
    (void)view;
    (void)item;
    (void)font;
    if (menu != nil)
        [menu update];
    // Without the Carbon tracking service, update the model but remain closed.
    _mFlags.isOpen = NO;
}

- (void)setupCarbonMenuBar { _mFlags.menuRefHasEverExisted = YES; }
- (void)setAsMainCarbonMenuBar { _mFlags.menuRefCheckedOutForMainMenu = YES; }
- (void)clearAsMainCarbonMenuBar { _mFlags.menuRefCheckedOutForMainMenu = NO; }
- (signed char)_carbonMenuHasBeenInstantiatedAndPopulated { return _mFlags.menuRefHasEverExisted; }
- (signed char)_isLinkedToShortcut { return NO; }
- (id)menuAppearance { return nil; }
- (void)setMenuAppearance:(NSAppearance *)appearance { (void)appearance; }

- (void)dealloc
{
    [_checkoutTokens removeAllObjects];
    _menu = nil;
}
@end
