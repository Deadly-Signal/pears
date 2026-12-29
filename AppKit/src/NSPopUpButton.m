// SPDX-License-Identifier: MIT
#import <AppKit/NSPopUpButton.h>
#import <AppKit/NSMenu.h>
#import <AppKit/NSMenuItem.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char MenuKey, SelectedItemKey, PullsDownKey, AutoenablesKey;
static char PreferredEdgeKey, UsesItemKey, AltersStateKey;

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
    objc_setAssociatedObject(self, &MenuKey, menu, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([menu indexOfItem:objc_getAssociatedObject(self, &SelectedItemKey)] < 0)
        objc_setAssociatedObject(self, &SelectedItemKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self synchronizeTitleAndSelectedItem];
}
- (NSArray *)itemArray { return self.menu.itemArray ?: @[]; }
- (NSInteger)numberOfItems { return self.menu.numberOfItems; }
- (NSMenuItem *)itemAtIndex:(NSInteger)i { return [self.menu itemAtIndex:i]; }
- (NSMenuItem *)lastItem { return [self itemAtIndex:self.numberOfItems - 1]; }
- (NSMenuItem *)selectedItem
{
    NSMenuItem *item = objc_getAssociatedObject(self, &SelectedItemKey);
    return [self.menu indexOfItem:item] < 0 ? nil : item;
}
- (NSInteger)indexOfSelectedItem { return [self.menu indexOfItem:self.selectedItem]; }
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
    if (self.usesItemFromMenu && self.selectedItem)
        [super setTitle:self.selectedItem.title];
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
    [self.menu insertItemWithTitle:title action:NULL keyEquivalent:@"" atIndex:index];
    if (self.selectedItem == nil && self.numberOfItems) [self selectItemAtIndex:0];
}
- (void)removeAllItems
{
    [self.menu removeAllItems];
    objc_setAssociatedObject(self, &SelectedItemKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self synchronizeTitleAndSelectedItem];
}
- (void)removeItemAtIndex:(NSInteger)index
{
    NSMenuItem *item = [self itemAtIndex:index];
    if (item == self.selectedItem)
        objc_setAssociatedObject(self, &SelectedItemKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self.menu removeItemAtIndex:index];
    if (!self.selectedItem && self.numberOfItems) [self selectItemAtIndex:0];
}
- (void)removeItemWithTitle:(NSString *)title
{
    [self removeItemAtIndex:[self indexOfItemWithTitle:title]];
}
- (NSInteger)indexOfItem:(NSMenuItem *)item { return [self.menu indexOfItem:item]; }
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
    if ([self.menu indexOfItem:item] < 0) return;
    objc_setAssociatedObject(self, &SelectedItemKey, item, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self synchronizeTitleAndSelectedItem];
}
- (void)selectItemAtIndex:(NSInteger)index { [self selectItem:[self itemAtIndex:index]]; }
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
{ objc_setAssociatedObject(self, &PullsDownKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (signed char)autoenablesItems
{ return [objc_getAssociatedObject(self, &AutoenablesKey) charValue]; }
- (void)setAutoenablesItems:(signed char)value
{ objc_setAssociatedObject(self, &AutoenablesKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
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
{ objc_setAssociatedObject(self, &AltersStateKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (unsigned long long)preferredEdge
{ return [objc_getAssociatedObject(self, &PreferredEdgeKey) unsignedLongLongValue]; }
- (void)setPreferredEdge:(unsigned long long)value
{ objc_setAssociatedObject(self, &PreferredEdgeKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (void)moveUp:(id)sender { (void)sender; [self selectItemAtIndex:self.indexOfSelectedItem - 1]; }
- (void)moveDown:(id)sender { (void)sender; [self selectItemAtIndex:self.indexOfSelectedItem + 1]; }
@end
