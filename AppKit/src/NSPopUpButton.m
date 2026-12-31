// SPDX-License-Identifier: MIT
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char MenuKey, SelectedItemKey, PullsDownKey, AutoenablesKey;
static char PreferredEdgeKey, UsesItemKey, AltersStateKey, ArrowPositionKey;
char PopupTrackingOwnerKey;
extern char PearsPopupSelectionHandlerKey;

static BOOL NSPopUpButtonCanSelectItem(NSPopUpButton *button, NSInteger index)
{
    if (index < 0 || index >= button.numberOfItems)
        return NO;
    NSMenuItem *item = [button itemAtIndex:index];
    return item != nil && item.isEnabled && !item.isHidden && !item.isSeparatorItem;
}

static void NSPopUpButtonMoveSelection(NSPopUpButton *button, NSInteger direction)
{
    NSInteger count = button.numberOfItems;
    if (count <= 0 || (direction != -1 && direction != 1))
        return;
    NSInteger index = button.indexOfSelectedItem;
    if (index < 0)
        index = direction > 0 ? -1 : count;
    for (index += direction; index >= 0 && index < count; index += direction) {
        if (NSPopUpButtonCanSelectItem(button, index)) {
            NSMenuItem *previous = button.selectedItem;
            [button selectItemAtIndex:index];
            if (previous != button.selectedItem && button.action != NULL)
                [button sendAction:button.action to:button.target];
            return;
        }
    }
}

@implementation NSPopUpButton

- (instancetype)initWithFrame:(NSRect)frame
{
    return [self initWithFrame:frame pullsDown:0];
}

- (instancetype)initWithFrame:(NSRect)frame pullsDown:(signed char)down
{
    self = [super initWithFrame:frame];
    if (self) {
        self.menu = [[NSMenu alloc] initWithTitle:@""];
        self.pullsDown = down;
        self.autoenablesItems = 1;
        self.usesItemFromMenu = 1;
        self.altersStateOfSelectedItem = 1;
    }
    return self;
}

- (NSMenu *)menu { return objc_getAssociatedObject(self, &MenuKey); }
- (void)setMenu:(NSMenu *)menu
{
    NSMenu *oldMenu = self.menu;
    NSMenuItem *oldSelection = self.selectedItem;
    if (oldMenu != menu && oldSelection != nil && self.altersStateOfSelectedItem)
        oldSelection.state = 0;
    objc_setAssociatedObject(self, &MenuKey, menu, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (menu != nil) {
        menu.autoenablesItems = self.autoenablesItems;
    }
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(setMenu:)])
        [cell setMenu:menu];
    NSMenuItem *selected = self.selectedItem;
    if (selected == nil && !self.pullsDown) {
        for (NSInteger index = 0; index < menu.numberOfItems; index++) {
            if (NSPopUpButtonCanSelectItem(self, index)) {
                selected = [menu itemAtIndex:index];
                break;
            }
        }
    }
    objc_setAssociatedObject(self, &SelectedItemKey, selected,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (self.altersStateOfSelectedItem && selected != nil)
        selected.state = 1;
    [self synchronizeTitleAndSelectedItem];
}
- (void)setCell:(id)cell
{
    [super setCell:cell];
    if ([cell respondsToSelector:@selector(setArrowPosition:)])
        [cell setArrowPosition:self.arrowPosition];
    if ([cell respondsToSelector:@selector(setPullsDown:)])
        [cell setPullsDown:self.pullsDown];
    if ([cell respondsToSelector:@selector(setPreferredEdge:)])
        [cell setPreferredEdge:self.preferredEdge];
    if ([cell respondsToSelector:@selector(setMenu:)])
        [cell setMenu:self.menu];
    [self synchronizeTitleAndSelectedItem];
}
- (NSArray *)itemArray { return self.menu.itemArray ?: @[]; }
- (NSInteger)numberOfItems { return self.menu.numberOfItems; }
- (NSMenuItem *)itemAtIndex:(NSInteger)i { return [self.menu itemAtIndex:i]; }
- (NSMenuItem *)lastItem { return [self itemAtIndex:self.numberOfItems - 1]; }
- (NSMenuItem *)selectedItem
{
    NSMenuItem *item = objc_getAssociatedObject(self, &SelectedItemKey);
    NSMenu *menu = self.menu;
    // Sending indexOfItem: to nil yields integer zero, which would make a
    // detached selection look like the first item. Membership is meaningful
    // only when both the menu and the remembered item still exist.
    return menu != nil && item != nil && [menu indexOfItem:item] >= 0 ? item : nil;
}
- (NSInteger)indexOfSelectedItem
{
    NSMenuItem *item = self.selectedItem;
    return item == nil ? -1 : [self.menu indexOfItem:item];
}
- (NSInteger)selectedTag { return self.selectedItem ? self.selectedItem.tag : -1; }
- (NSArray *)itemTitles
{
    NSMutableArray *titles = [NSMutableArray array];
    for (NSMenuItem *item in self.itemArray) [titles addObject:item.title ?: @""];
    return [titles copy];
}
- (NSString *)titleOfSelectedItem { return self.selectedItem.title; }
- (void)synchronizeTitleAndSelectedItem
{
    if (!self.usesItemFromMenu)
        return;
    id cell = self.cell;
    NSInteger index = self.indexOfSelectedItem;
    if ([cell respondsToSelector:@selector(selectItemAtIndex:)] && index >= 0)
        [cell selectItemAtIndex:index];
    [super setTitle:self.selectedItem.title ?: @""];
}
- (void)addItemWithTitle:(NSString *)title
{
    NSMenuItem *item = [self.menu addItemWithTitle:title action:NULL keyEquivalent:@""];
    if (self.selectedItem == nil) [self selectItem:item];
}
- (void)addItemsWithTitles:(NSArray *)titles
{
    for (NSString *title in titles) [self addItemWithTitle:title];
}
- (void)insertItemWithTitle:(NSString *)title atIndex:(NSInteger)index
{
    if (index < 0 || index > self.numberOfItems)
        return;
    [self.menu insertItemWithTitle:title action:NULL keyEquivalent:@"" atIndex:index];
    if (self.selectedItem == nil && !self.pullsDown) {
        NSInteger selectable = index;
        if (!NSPopUpButtonCanSelectItem(self, selectable)) {
            for (selectable = 0; selectable < self.numberOfItems; selectable++) {
                if (NSPopUpButtonCanSelectItem(self, selectable))
                    break;
            }
        }
        if (selectable < self.numberOfItems)
            [self selectItemAtIndex:selectable];
    }
}
- (void)removeAllItems
{
    NSMenuItem *previous = self.selectedItem;
    [self.menu removeAllItems];
    objc_setAssociatedObject(self, &SelectedItemKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (self.altersStateOfSelectedItem)
        previous.state = 0;
    [self synchronizeTitleAndSelectedItem];
}
- (void)removeItemAtIndex:(NSInteger)index
{
    NSMenuItem *item = [self itemAtIndex:index];
    if (item == nil)
        return;
    BOOL removedSelection = item == self.selectedItem;
    if (removedSelection) {
        if (self.altersStateOfSelectedItem)
            item.state = 0;
        objc_setAssociatedObject(self, &SelectedItemKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    [self.menu removeItemAtIndex:index];
    if (removedSelection && !self.pullsDown) {
        NSInteger replacement = index < self.numberOfItems ? index : self.numberOfItems - 1;
        for (NSInteger distance = 0; distance < self.numberOfItems; distance++) {
            NSInteger candidate = replacement - distance;
            if (candidate >= 0 && NSPopUpButtonCanSelectItem(self, candidate)) {
                [self selectItemAtIndex:candidate];
                break;
            }
            candidate = replacement + distance + 1;
            if (candidate < self.numberOfItems && NSPopUpButtonCanSelectItem(self, candidate)) {
                [self selectItemAtIndex:candidate];
                break;
            }
        }
    }
    [self synchronizeTitleAndSelectedItem];
}
- (void)removeItemWithTitle:(NSString *)title
{
    NSInteger index = [self indexOfItemWithTitle:title];
    if (index >= 0)
        [self removeItemAtIndex:index];
}
- (NSInteger)indexOfItem:(NSMenuItem *)item
{
    NSMenu *menu = self.menu;
    return menu == nil || item == nil ? -1 : [menu indexOfItem:item];
}
- (NSInteger)indexOfItemWithRepresentedObject:(id)object
{ return [self.menu indexOfItemWithRepresentedObject:object]; }
- (NSInteger)indexOfItemWithTag:(NSInteger)tag { return [self.menu indexOfItemWithTag:tag]; }
- (NSInteger)indexOfItemWithTarget:(id)target andAction:(SEL)action
{ return [self.menu indexOfItemWithTarget:target andAction:action]; }
- (NSInteger)indexOfItemWithTitle:(NSString *)title { return [self.menu indexOfItemWithTitle:title]; }
- (NSString *)itemTitleAtIndex:(NSInteger)index { return [self itemAtIndex:index].title; }
- (NSMenuItem *)itemWithTitle:(NSString *)title { return [self.menu itemWithTitle:title]; }
- (void)selectItem:(NSMenuItem *)item
{
    // Public selection is membership-based. Enabled/hidden/separator checks
    // apply to keyboard navigation and menu presentation, not programmatic
    // selection (the cell forwards this item to its index-based selector).
    if (item == nil || [self.menu indexOfItem:item] < 0) return;
    NSInteger index = [self.menu indexOfItem:item];
    if (index < 0) return;
    NSMenuItem *previous = self.selectedItem;
    if (previous != item) {
        if (self.altersStateOfSelectedItem && previous != nil &&
            previous.state > 0)
            previous.state = 0;
        if (self.altersStateOfSelectedItem)
            item.state = 1;
    }
    objc_setAssociatedObject(self, &SelectedItemKey, item, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self synchronizeTitleAndSelectedItem];
}
- (void)selectItemAtIndex:(NSInteger)index
{
    if (index >= 0 && index < self.numberOfItems)
        [self selectItem:[self itemAtIndex:index]];
}
- (signed char)selectItemWithTag:(NSInteger)tag
{
    NSInteger index = [self indexOfItemWithTag:tag];
    if (index < 0) return 0;
    [self selectItemAtIndex:index];
    return 1;
}
- (void)selectItemWithTitle:(NSString *)title { [self selectItem:[self itemWithTitle:title]]; }
- (void)setTitle:(NSString *)title
{
    [super setTitle:title];
    if (self.usesItemFromMenu) [self selectItemWithTitle:title];
}
- (signed char)pullsDown { return [objc_getAssociatedObject(self, &PullsDownKey) charValue]; }
- (void)setPullsDown:(signed char)value
{
    BOOL pullsDown = value != 0;
    if (self.pullsDown == pullsDown)
        return;
    objc_setAssociatedObject(self, &PullsDownKey, @(pullsDown),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([self.cell respondsToSelector:@selector(setPullsDown:)])
        [self.cell setPullsDown:pullsDown];
    // A pull-down menu does not present its first item as the button value.
    // Retain the menu's current selection so switching styles is reversible.
    if (!pullsDown && self.selectedItem == nil) {
        for (NSInteger index = 0; index < self.numberOfItems; index++) {
            if (NSPopUpButtonCanSelectItem(self, index)) {
                [self selectItemAtIndex:index];
                break;
            }
        }
    }
    [self setNeedsDisplay:YES];
}
- (signed char)autoenablesItems
{ return [objc_getAssociatedObject(self, &AutoenablesKey) charValue]; }
- (void)setAutoenablesItems:(signed char)value
{
    objc_setAssociatedObject(self, &AutoenablesKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // The popup's menu owns validation and item enablement during tracking.
    // Keep that policy in sync both when configured and when a menu is replaced.
    self.menu.autoenablesItems = value;
}
- (signed char)usesItemFromMenu
{ return [objc_getAssociatedObject(self, &UsesItemKey) charValue]; }
- (void)setUsesItemFromMenu:(signed char)value
{
    objc_setAssociatedObject(self, &UsesItemKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self synchronizeTitleAndSelectedItem];
}
- (signed char)altersStateOfSelectedItem
{ return [objc_getAssociatedObject(self, &AltersStateKey) charValue]; }
- (void)setAltersStateOfSelectedItem:(signed char)value
{
    BOOL alters = value != 0;
    if (self.altersStateOfSelectedItem == alters)
        return;
    if (!alters && self.selectedItem != nil)
        self.selectedItem.state = 0;
    objc_setAssociatedObject(self, &AltersStateKey, @(alters),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (alters && self.selectedItem != nil)
        self.selectedItem.state = 1;
}
- (unsigned long long)preferredEdge
{ return [objc_getAssociatedObject(self, &PreferredEdgeKey) unsignedLongLongValue]; }
- (void)setPreferredEdge:(unsigned long long)value
{
    objc_setAssociatedObject(self, &PreferredEdgeKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([self.cell respondsToSelector:@selector(setPreferredEdge:)])
        [self.cell setPreferredEdge:value];
}
- (unsigned long long)arrowPosition
{ return [objc_getAssociatedObject(self, &ArrowPositionKey) unsignedLongLongValue]; }
- (void)setArrowPosition:(unsigned long long)value
{
    if (value > 2) value = 0;
    objc_setAssociatedObject(self, &ArrowPositionKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([self.cell respondsToSelector:@selector(setArrowPosition:)])
        [self.cell setArrowPosition:value];
    [self setNeedsDisplay:YES];
}
- (void)moveUp:(id)sender
{
    (void)sender;
    NSPopUpButtonMoveSelection(self, -1);
}
- (void)moveDown:(id)sender
{
    (void)sender;
    NSPopUpButtonMoveSelection(self, 1);
}

- (void)keyDown:(NSEvent *)event
{
    if (!self.isEnabled || event.type != NSEventTypeKeyDown) {
        [super keyDown:event];
        return;
    }
    if (event.keyCode == 126) {
        [self moveUp:event];
        return;
    }
    if (event.keyCode == 125) {
        [self moveDown:event];
        return;
    }
    if (event.keyCode == 49 || event.keyCode == 36 || event.keyCode == 76) {
        [self performClick:event];
        return;
    }
    [super keyDown:event];
}

- (void)performClick:(id)sender
{
    (void)sender;
    if (!self.isEnabled || self.menu.numberOfItems == 0)
        return;

    NSMenuItem *initialItem = self.selectedItem;
    NSInteger initialIndex = [self.menu indexOfItem:initialItem];
    if (!NSPopUpButtonCanSelectItem(self, initialIndex)) {
        initialItem = nil;
        for (NSInteger index = 0; index < self.numberOfItems; index++) {
            if (NSPopUpButtonCanSelectItem(self, index)) {
                initialItem = [self itemAtIndex:index];
                break;
            }
        }
    }
    if (initialItem == nil)
        return;
    NSPoint anchor = NSMakePoint(NSMinX(self.bounds), NSMaxY(self.bounds));
    objc_setAssociatedObject(self.menu, &PopupTrackingOwnerKey, self,
                             OBJC_ASSOCIATION_ASSIGN);
    __weak NSPopUpButton *weakButton = self;
    objc_setAssociatedObject(self.menu, &PearsPopupSelectionHandlerKey,
        [^(NSMenuItem *chosenItem) {
            NSPopUpButton *button = weakButton;
            if (button == nil || chosenItem == nil ||
                [button.menu indexOfItem:chosenItem] < 0 ||
                !chosenItem.enabled || chosenItem.hidden ||
                chosenItem.separatorItem)
                return;
            NSMenuItem *oldItem = button.selectedItem;
            [button selectItem:chosenItem];
            if (oldItem != chosenItem && button.action != NULL)
                [button sendAction:button.action to:button.target];
        } copy], OBJC_ASSOCIATION_COPY_NONATOMIC);
    SEL edgeSelector = @selector(popUpMenuPositioningItem:atLocation:inView:preferredEdge:);
    BOOL shown;
    if ([self.menu respondsToSelector:edgeSelector]) {
        BOOL (*sendEdgePopup)(id, SEL, NSMenuItem *, NSPoint, id, unsigned long long) =
            (BOOL (*)(id, SEL, NSMenuItem *, NSPoint, id, unsigned long long))objc_msgSend;
        shown = sendEdgePopup(self.menu, edgeSelector, initialItem, anchor, self,
                              self.preferredEdge);
    } else {
        // Preserve the requested edge as placement metadata for menu backends
        // that implement placement separately from the legacy popup selector.
        static char PopupPreferredEdgeKey;
        objc_setAssociatedObject(self.menu, &PopupPreferredEdgeKey,
                                 @(self.preferredEdge), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        shown = [self.menu popUpMenuPositioningItem:initialItem
                                        atLocation:anchor inView:self];
    }
    if (!shown)
        return;
    // Menu tracking is hosted in a non-modal window on pearOS. The menu owns
    // final pointer dispatch; this weak callback updates the control selection
    // only after that dispatch has resolved a live, actionable menu item.
}
- (id)accessibilityRole { return @"AXPopUpButton"; }
- (id)accessibilityRoleAttribute { return @"AXPopUpButton"; }
- (id)accessibilityValue { return self.titleOfSelectedItem ?: self.title ?: @""; }
- (id)accessibilityValueAttribute { return [self accessibilityValue]; }
- (id)accessibilityHelp { return @"Choose an item from the popup menu."; }
- (id)accessibilityHelpAttribute { return [self accessibilityHelp]; }
- (signed char)isAccessibilityEnabled { return self.isEnabled; }
- (signed char)accessibilityEnabledAttribute { return self.isEnabled; }
- (signed char)isAccessibilityFocused { return self.window != nil &&
    self.window.firstResponder == self; }
- (signed char)accessibilityFocusedAttribute { return [self isAccessibilityFocused]; }
- (NSArray *)accessibilityChildrenAttribute { return self.itemArray; }
- (NSArray *)accessibilityChildrenInNavigationOrderAttribute
{ return self.itemArray; }
- (NSArray *)accessibilitySelectedChildrenAttribute
{ return self.selectedItem == nil ? @[] : @[self.selectedItem]; }
- (NSArray *)accessibilityActionNames
{ return @[@"AXPress", @"AXIncrement", @"AXDecrement"]; }
- (BOOL)accessibilityPerformAction:(NSString *)action
{
    if ([action isEqualToString:@"AXPress"]) {
        [self performClick:self];
        return self.isEnabled && self.numberOfItems > 0;
    }
    if ([action isEqualToString:@"AXIncrement"]) return [self accessibilityPerformIncrement];
    if ([action isEqualToString:@"AXDecrement"]) return [self accessibilityPerformDecrement];
    return NO;
}
- (BOOL)accessibilityPerformIncrement
{
    if (!self.isEnabled) return NO;
    NSInteger oldIndex = self.indexOfSelectedItem;
    NSPopUpButtonMoveSelection(self, 1);
    return self.indexOfSelectedItem != oldIndex;
}
- (BOOL)accessibilityPerformDecrement
{
    if (!self.isEnabled) return NO;
    NSInteger oldIndex = self.indexOfSelectedItem;
    NSPopUpButtonMoveSelection(self, -1);
    return self.indexOfSelectedItem != oldIndex;
}
@end
