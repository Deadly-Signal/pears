// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbar.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

static NSMapTable *PearsToolbarItemTargets;
static char PearsToolbarItemActionKey;
static char PearsToolbarGroupSelectedIndexKey;

static NSMapTable *PearsToolbarTargets(void)
{
    @synchronized ([NSToolbarItem class]) {
        if (PearsToolbarItemTargets == nil)
            PearsToolbarItemTargets = [NSMapTable weakToWeakObjectsMapTable];
        return PearsToolbarItemTargets;
    }
}

@implementation NSToolbar
- (instancetype)initWithIdentifier:(NSString *)identifier
{
    self = [super init];
    if (self) {
        _toolbarIdentifier = [identifier copy];
        _currentItems = [[NSMutableArray alloc] init];
        _currentItemIdentifiers = [[NSMutableArray alloc] init];
    }
    return self;
}
- (NSString *)identifier { return _toolbarIdentifier; }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (NSArray *)items { return [_currentItems copy]; }
- (NSArray *)itemIdentifiers { return [_currentItemIdentifiers copy]; }
- (void)setItemIdentifiers:(NSArray *)identifiers
{
    [_currentItems removeAllObjects];
    [_currentItemIdentifiers removeAllObjects];
    for (id identifier in identifiers)
        [self insertItemWithItemIdentifier:identifier
                                  atIndex:(long long)_currentItems.count];
}
- (NSString *)selectedItemIdentifier { return _selectedItemIdentifier; }
- (void)setSelectedItemIdentifier:(NSString *)identifier
{
    _selectedItemIdentifier = [identifier copy];
}
- (NSArray *)visibleItems
{
    NSMutableArray *result = [[NSMutableArray alloc] init];
    for (NSToolbarItem *item in _currentItems) {
        if (item.enabled)
            [result addObject:item];
    }
    return result;
}
- (NSArray *)_allowedItemIdentifiers { return [_currentItemIdentifiers copy]; }
- (NSArray *)_defaultItems { return [_currentItems copy]; }
- (NSArray *)_selectableItems { return [self visibleItems]; }
- (void)insertItemWithItemIdentifier:(NSString *)identifier atIndex:(long long)index
{
    if (!identifier || [_currentItemIdentifiers containsObject:identifier]) return;
    if (index < 0) index = 0;
    if ((NSUInteger)index > _currentItems.count) index = (long long)_currentItems.count;
    NSToolbarItem *item = [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
    [item _setToolbar:self];
    [_currentItems insertObject:item atIndex:(NSUInteger)index];
    [_currentItemIdentifiers insertObject:[identifier copy] atIndex:(NSUInteger)index];
}
- (void)removeItemAtIndex:(long long)index
{
    if (index < 0 || (NSUInteger)index >= _currentItems.count) return;
    NSToolbarItem *item = [_currentItems objectAtIndex:(NSUInteger)index];
    [item _setToolbar:nil];
    [_currentItems removeObjectAtIndex:(NSUInteger)index];
    [_currentItemIdentifiers removeObjectAtIndex:(NSUInteger)index];
    if ([_selectedItemIdentifier isEqualToString:item.itemIdentifier])
        _selectedItemIdentifier = nil;
}
- (void)removeItemWithItemIdentifier:(NSString *)identifier
{
    NSUInteger index = [_currentItemIdentifiers indexOfObject:identifier];
    if (index != NSNotFound) [self removeItemAtIndex:(long long)index];
}
@end

@implementation NSToolbarItem
- (instancetype)initWithItemIdentifier:(NSString *)identifier
{
    self = [super init];
    if (self) {
        _itemIdentifier = [identifier copy];
        _label = [identifier copy];
        _paletteLabel = [identifier copy];
        _tbiFlags.isEnabled = 1;
    }
    return self;
}
- (NSString *)itemIdentifier { return _itemIdentifier; }
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value { _title = [value copy]; }
- (NSString *)label { return _label; }
- (void)setLabel:(NSString *)value { _label = [value copy]; }
- (NSString *)paletteLabel { return _paletteLabel; }
- (void)setPaletteLabel:(NSString *)value { _paletteLabel = [value copy]; }
- (NSString *)toolTip { return _toolTip; }
- (void)setToolTip:(NSString *)value { _toolTip = [value copy]; }
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)value { _image = value; }
- (NSView *)view { return _view; }
- (void)setView:(NSView *)value { _view = value; }
- (long long)tag { return _tag; }
- (void)setTag:(long long)value { _tag = value; }
- (id)target
{
    @synchronized ([NSToolbarItem class]) {
        return [PearsToolbarTargets() objectForKey:self];
    }
}
- (void)setTarget:(id)value
{
    @synchronized ([NSToolbarItem class]) {
        NSMapTable *targets = PearsToolbarTargets();
        if (value == nil)
            [targets removeObjectForKey:self];
        else
            [targets setObject:value forKey:self];
    }
}
- (SEL)action
{
    return (SEL)[objc_getAssociatedObject(self, &PearsToolbarItemActionKey) pointerValue];
}
- (void)setAction:(SEL)value
{
    NSValue *boxed = value == NULL ? nil : [NSValue valueWithPointer:(const void *)value];
    objc_setAssociatedObject(self, &PearsToolbarItemActionKey, boxed,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (signed char)isEnabled { return _tbiFlags.isEnabled; }
- (void)setEnabled:(signed char)value
{
    _tbiFlags.isEnabled = value != 0;
}
- (NSToolbar *)toolbar { return _toolbar; }
- (void)_setToolbar:(NSToolbar *)toolbar { _toolbar = toolbar; }
- (NSToolbarItemGroup *)itemGroup { return _itemGroup; }
- (void)setItemGroup:(NSToolbarItemGroup *)group { _itemGroup = group; }
@end

@implementation NSToolbarItemGroup {
    NSMutableArray *_groupItems;
    long long _controlRepresentation;
    long long _selectionMode;
    NSString *_title;
    NSImage *_image;
    id _target;
    SEL _action;
    unsigned long long _itemPosition;
    struct { unsigned int dirtiedLayout:1; } _giFlags;
}
- (NSArray *)subitems { return [_groupItems copy] ?: @[]; }
- (void)setSubitems:(NSArray *)items
{
    for (NSToolbarItem *item in _groupItems)
        if (item.itemGroup == self)
            item.itemGroup = nil;
    _groupItems = [[NSMutableArray alloc] initWithArray:items ?: @[]];
    for (NSToolbarItem *item in _groupItems)
        item.itemGroup = self;
    if (self.selectedIndex >= (long long)_groupItems.count)
        self.selectedIndex = -1;
}
- (long long)controlRepresentation { return _controlRepresentation; }
- (void)setControlRepresentation:(long long)value { _controlRepresentation = value; }
- (long long)selectionMode { return _selectionMode; }
- (void)setSelectionMode:(long long)value { _selectionMode = value; }
- (long long)selectedIndex
{
    id value = objc_getAssociatedObject(self, &PearsToolbarGroupSelectedIndexKey);
    return value == nil ? -1 : [value longLongValue];
}
- (void)setSelectedIndex:(long long)value
{
    long long count = (long long)_groupItems.count;
    if (value < 0 || value >= count)
        value = -1;
    objc_setAssociatedObject(self, &PearsToolbarGroupSelectedIndexKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value { _title = [value copy]; }
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)value { _image = value; }
- (id)target { return _target; }
- (void)setTarget:(id)value { _target = value; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)value { _action = value; }
@end
