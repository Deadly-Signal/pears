// SPDX-License-Identifier: MIT
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <objc/message.h>

static BOOL pears_menu_key_equivalent_input(id input, NSString **characters,
                                            unsigned long long *modifierFlags,
                                            BOOL *requiresModifierMatch)
{
    if ([input isKindOfClass:[NSString class]]) {
        *characters = input;
        *modifierFlags = 0;
        *requiresModifierMatch = NO;
        return [*characters length] != 0;
    }
    SEL typeSelector = @selector(type);
    SEL modifiersSelector = @selector(modifierFlags);
    SEL charactersSelector = @selector(charactersIgnoringModifiers);
    // TODO: Translate keyCode through the active keyboard layout when the
    // pearOS event payload exposes no character string.
    if (![input respondsToSelector:typeSelector] ||
        ![input respondsToSelector:modifiersSelector] ||
        ![input respondsToSelector:charactersSelector])
        return NO;

    NSEventType (*getType)(id, SEL) = (NSEventType (*)(id, SEL))objc_msgSend;
    unsigned long long (*getModifiers)(id, SEL) =
        (unsigned long long (*)(id, SEL))objc_msgSend;
    NSString *(*getCharacters)(id, SEL) =
        (NSString *(*)(id, SEL))objc_msgSend;
    if (getType(input, typeSelector) != NSEventTypeKeyDown)
        return NO;
    *characters = getCharacters(input, charactersSelector);
    *modifierFlags = getModifiers(input, modifiersSelector);
    *requiresModifierMatch = YES;
    return [*characters length] != 0;
}

@implementation NSMenu

- (instancetype)initWithTitle:(NSString *)title
{
    self = [super init];
    if (self != nil) {
        _title = [title copy] ?: @"";
        _itemArray = [[NSMutableArray alloc] init];
    }
    return self;
}

- (NSString *)title { return _title; }

- (void)setTitle:(NSString *)title
{
    _title = [title copy] ?: @"";
}

- (NSArray *)itemArray { return _itemArray; }
- (NSInteger)numberOfItems { return (NSInteger)[_itemArray count]; }

- (NSInteger)indexOfItem:(NSMenuItem *)item
{
    NSUInteger index = [_itemArray indexOfObjectIdenticalTo:item];
    return index == NSNotFound ? -1 : (NSInteger)index;
}

- (NSInteger)indexOfItemWithRepresentedObject:(id)object
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        if ([[_itemArray objectAtIndex:index] representedObject] == object)
            return (NSInteger)index;
    }
    return -1;
}

- (NSInteger)indexOfItemWithSubmenu:(NSMenu *)submenu
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        if ([[_itemArray objectAtIndex:index] submenu] == submenu)
            return (NSInteger)index;
    }
    return -1;
}

- (NSInteger)indexOfItemWithTag:(NSInteger)tag
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        if ([[_itemArray objectAtIndex:index] tag] == tag)
            return (NSInteger)index;
    }
    return -1;
}

- (NSInteger)indexOfItemWithTarget:(id)target andAction:(SEL)action
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        NSMenuItem *item = [_itemArray objectAtIndex:index];
        if (item.target == target && item.action == action)
            return (NSInteger)index;
    }
    return -1;
}

- (NSInteger)indexOfItemWithTitle:(NSString *)title
{
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        if ([[[_itemArray objectAtIndex:index] title] isEqualToString:title])
            return (NSInteger)index;
    }
    return -1;
}

- (NSMenuItem *)itemWithTitle:(NSString *)title
{
    NSInteger index = [self indexOfItemWithTitle:title];
    return index < 0 ? nil : [self itemAtIndex:index];
}

- (NSMenuItem *)itemAtIndex:(NSInteger)index
{
    if (index < 0 || index >= self.numberOfItems)
        return nil;
    return [_itemArray objectAtIndex:(NSUInteger)index];
}

- (void)addItem:(NSMenuItem *)item
{
    [self insertItem:item atIndex:self.numberOfItems];
}

- (void)insertItem:(NSMenuItem *)item atIndex:(NSInteger)index
{
    if (item == nil)
        return;

    NSMenu *previousMenu = item.menu;
    if (previousMenu != nil && previousMenu != self)
        [previousMenu removeItem:item];
    else if (previousMenu == self)
        [_itemArray removeObjectIdenticalTo:item];

    NSInteger count = self.numberOfItems;
    NSUInteger insertionIndex = (index < 0 || index > count)
        ? (NSUInteger)count : (NSUInteger)index;
    [_itemArray insertObject:item atIndex:insertionIndex];
    [item setMenu:self];
}

- (NSMenuItem *)addItemWithTitle:(NSString *)title
                          action:(SEL)action
                   keyEquivalent:(NSString *)keyEquivalent
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title
                                                  action:action
                                           keyEquivalent:keyEquivalent];
    [self addItem:item];
    return item;
}

- (NSMenuItem *)insertItemWithTitle:(NSString *)title
                              action:(SEL)action
                       keyEquivalent:(NSString *)keyEquivalent
                             atIndex:(NSInteger)index
{
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title
                                                  action:action
                                           keyEquivalent:keyEquivalent];
    [self insertItem:item atIndex:index];
    return item;
}

- (void)removeItem:(NSMenuItem *)item
{
    if (item == nil)
        return;
    [_itemArray removeObjectIdenticalTo:item];
    if (item.menu == self)
        [item setMenu:nil];
}

- (void)removeItemAtIndex:(NSInteger)index
{
    NSMenuItem *item = [self itemAtIndex:index];
    if (item != nil)
        [self removeItem:item];
}

- (void)performActionForItemAtIndex:(NSInteger)index
{
    NSMenuItem *item = [self itemAtIndex:index];
    if (item.enabled && item.action != NULL && item.target != nil)
        ((void (*)(id, SEL, id))objc_msgSend)(item.target, item.action, item);
}

- (BOOL)performKeyEquivalent:(id)event
{
    NSString *characters = nil;
    unsigned long long modifiers = 0;
    BOOL requiresModifierMatch = NO;
    if (!pears_menu_key_equivalent_input(event, &characters, &modifiers,
                                         &requiresModifierMatch))
        return NO;
    for (NSUInteger index = 0; index < [_itemArray count]; index++) {
        NSMenuItem *item = [_itemArray objectAtIndex:index];
        unsigned long long required = item.keyEquivalentModifierMask & 0x00ff0000ULL;
        unsigned long long actual = modifiers & 0x00ff0000ULL;
        if (item.enabled && [item.keyEquivalent isEqualToString:characters] &&
            (!requiresModifierMatch || required == actual) &&
            item.action != NULL && item.target != nil) {
            [self performActionForItemAtIndex:(NSInteger)index];
            return YES;
        }
    }
    return NO;
}

- (void)update
{
    // NSMenu's full delegate-driven validation requires the event/menu loop.
    // This storage-only slice intentionally leaves item state unchanged.
}

- (void)removeAllItems
{
    for (NSMenuItem *item in _itemArray) {
        if (item.menu == self)
            [item setMenu:nil];
    }
    [_itemArray removeAllObjects];
}

@end
