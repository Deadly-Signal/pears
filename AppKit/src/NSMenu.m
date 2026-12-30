// SPDX-License-Identifier: MIT
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface PearsNSMenuState : NSObject
@property (nonatomic, weak) id<NSMenuDelegate> delegate;
@property (nonatomic) signed char autoenablesItems;
@property (nonatomic, weak) NSMenuItem *highlightedItem;
@property (nonatomic) BOOL tracking;
@property (nonatomic) NSPoint trackingLocation;
@end

@implementation PearsNSMenuState
@end

static char PearsNSMenuStateAssociationKey;

static PearsNSMenuState *pears_menu_state(NSMenu *menu, BOOL create)
{
    PearsNSMenuState *state = objc_getAssociatedObject(
        menu, &PearsNSMenuStateAssociationKey);
    if (state == nil && create) {
        state = [[PearsNSMenuState alloc] init];
        state.autoenablesItems = 1;
        objc_setAssociatedObject(menu, &PearsNSMenuStateAssociationKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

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

static id pears_menu_action_target(SEL action)
{
    if (action == NULL || NSApp == nil)
        return nil;

    NSResponder *responder = NSApp.keyWindow.firstResponder;
    id __strong visited[128] = { nil };
    NSUInteger count = 0;
    while (responder != nil && count < sizeof(visited) / sizeof(visited[0])) {
        BOOL alreadyVisited = NO;
        for (NSUInteger index = 0; index < count; index++) {
            if (visited[index] == responder) {
                alreadyVisited = YES;
                break;
            }
        }
        if (alreadyVisited)
            break;
        visited[count++] = responder;
        if ([responder respondsToSelector:action])
            return responder;
        responder = responder.nextResponder;
    }
    return [NSApp respondsToSelector:action] ? NSApp : nil;
}

static BOOL pears_menu_perform_action(NSMenu *menu, NSMenuItem *item,
                                      BOOL allowHidden)
{
    if (item == nil || !item.enabled || (item.hidden && !allowHidden) ||
        item.separatorItem || item.action == NULL)
        return NO;
    id target = item.target ?: pears_menu_action_target(item.action);
    if (target == nil || ![target respondsToSelector:item.action])
        return NO;

    PearsNSMenuState *state = pears_menu_state(menu, YES);
    state.tracking = NO;
    state.highlightedItem = nil;
    ((void (*)(id, SEL, id))objc_msgSend)(target, item.action, item);
    return YES;
}

@implementation NSMenu

- (instancetype)initWithTitle:(NSString *)title
{
    self = [super init];
    if (self != nil) {
        _title = [title copy] ?: @"";
        _itemArray = [[NSMutableArray alloc] init];
        (void)pears_menu_state(self, YES);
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

- (id<NSMenuDelegate>)delegate { return pears_menu_state(self, YES).delegate; }
- (void)setDelegate:(id<NSMenuDelegate>)delegate
{
    pears_menu_state(self, YES).delegate = delegate;
}
- (signed char)autoenablesItems
{
    return pears_menu_state(self, YES).autoenablesItems;
}
- (void)setAutoenablesItems:(signed char)autoenablesItems
{
    pears_menu_state(self, YES).autoenablesItems = autoenablesItems != 0;
}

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
        NSMenuItem *item = [_itemArray objectAtIndex:index];
        if (!item.hidden && [item.title isEqualToString:title])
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
    NSInteger previousIndex = previousMenu == nil ? -1 :
        [previousMenu indexOfItem:item];
    if (previousIndex < 0 && previousMenu != nil)
        [item setMenu:nil];
    else if (previousMenu != nil && previousMenu != self)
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
    NSUInteger index = [_itemArray indexOfObjectIdenticalTo:item];
    if (index != NSNotFound)
        [_itemArray removeObjectAtIndex:index];
    if (index != NSNotFound && item.menu == self)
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
    (void)pears_menu_perform_action(self, item, NO);
}

- (NSMenuItem *)highlightedItem
{
    return pears_menu_state(self, NO).highlightedItem;
}

- (void)highlightItem:(NSMenuItem *)item
{
    if (item != nil && ([self indexOfItem:item] < 0 || item.hidden ||
                        item.separatorItem))
        return;
    pears_menu_state(self, YES).highlightedItem = item;
}

- (BOOL)popUpMenuPositioningItem:(NSMenuItem *)item
                      atLocation:(NSPoint)location
                          inView:(id)view
{
    (void)view;
    [self update];
    if (item != nil && ([self indexOfItem:item] < 0 || !item.enabled ||
                        item.hidden || item.separatorItem))
        return NO;
    PearsNSMenuState *state = pears_menu_state(self, YES);
    state.trackingLocation = location;
    state.highlightedItem = item;
    state.tracking = YES;
    return YES;
}

- (void)cancelTracking
{
    PearsNSMenuState *state = pears_menu_state(self, NO);
    state.tracking = NO;
    state.highlightedItem = nil;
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
        if (item.enabled && (!item.hidden || item.allowsKeyEquivalentWhenHidden) &&
            (!item.alternate || (required & actual) != 0) &&
            [item.keyEquivalent isEqualToString:characters] &&
            (!requiresModifierMatch || required == actual) &&
            item.action != NULL) {
            if (pears_menu_perform_action(
                    self, item,
                    item.hidden && item.allowsKeyEquivalentWhenHidden))
                return YES;
        }
    }
    id<NSMenuDelegate> delegate = self.delegate;
    SEL delegateSelector = @selector(menuHasKeyEquivalent:forEvent:target:action:);
    if ([delegate respondsToSelector:delegateSelector]) {
        id target = nil;
        SEL action = NULL;
        signed char handled = ((signed char (*)(id, SEL, id, id, id *, SEL *))
                               objc_msgSend)(delegate, delegateSelector,
                                             characters, event, &target, &action);
        if (handled && target != nil && action != NULL &&
            [target respondsToSelector:action]) {
            ((void (*)(id, SEL, id))objc_msgSend)(target, action, event);
            return YES;
        }
    }
    return NO;
}

- (void)update
{
    id<NSMenuDelegate> delegate = self.delegate;
    SEL needsUpdateSelector = @selector(menuNeedsUpdate:);
    if ([delegate respondsToSelector:needsUpdateSelector])
        ((void (*)(id, SEL, id))objc_msgSend)(delegate, needsUpdateSelector, self);

    NSArray *items = [_itemArray copy];
    SEL updateItemSelector =
        @selector(menu:updateItem:atIndex:shouldCancel:);
    SEL validateItemSelector = @selector(validateMenuItem:);
    for (NSUInteger snapshotIndex = 0; snapshotIndex < [items count];
         snapshotIndex++) {
        NSMenuItem *item = [items objectAtIndex:snapshotIndex];
        NSInteger index = [self indexOfItem:item];
        if (index < 0 || item.hidden)
            continue;
        if ([delegate respondsToSelector:updateItemSelector]) {
            signed char shouldCancel = ((signed char (*)(id, SEL, id, id,
                                                          NSInteger,
                                                          signed char))
                objc_msgSend)(delegate, updateItemSelector, self, item, index, 0);
            if (shouldCancel)
                break;
        }
        if (self.autoenablesItems && item.action != NULL) {
            id target = item.target ?: pears_menu_action_target(item.action);
            if ([target respondsToSelector:validateItemSelector]) {
                BOOL enabled = ((BOOL (*)(id, SEL, id))objc_msgSend)(
                    target, validateItemSelector, item);
                [item setEnabled:enabled];
            } else {
                [item setEnabled:[target respondsToSelector:item.action]];
            }
        }
    }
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
