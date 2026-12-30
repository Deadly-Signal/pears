// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbar.h>
#import <AppKit/NSDesktopConstants.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSValue.h>
#import <limits.h>
#import <math.h>
#import <objc/runtime.h>

static NSMapTable *PearsToolbarItemTargets;
static char PearsToolbarItemActionKey;
static char PearsToolbarGroupSelectedIndexKey;
static char PearsToolbarApplyingConfigurationKey;
static char PearsToolbarAvailableWidthKey;
static char PearsToolbarClippedItemsKey;
static char PearsToolbarItemVisibilityPriorityKey;

@interface NSToolbar (PearsToolbarLayout)
- (void)pearsSetAvailableWidth:(double)width;
- (NSArray *)pearsClippedItems;
- (BOOL)pearsHasOverflowItems;
@end

static NSString *PearsToolbarConfigurationDefaultsKey(NSString *name)
{
    if (name.length == 0)
        return nil;
    return [@"NSToolbar.Configuration." stringByAppendingString:name];
}

static BOOL PearsToolbarIsApplyingConfiguration(NSToolbar *toolbar)
{
    return [objc_getAssociatedObject(toolbar,
                                     &PearsToolbarApplyingConfigurationKey)
                boolValue];
}

static void PearsToolbarSaveIfNeeded(NSToolbar *toolbar)
{
    if (toolbar.autosavesConfiguration &&
        !PearsToolbarIsApplyingConfiguration(toolbar))
        [toolbar saveConfigurationUsingName:toolbar.identifier];
}

static BOOL PearsToolbarIdentifierIsFlexibleSpace(NSString *identifier)
{
    return [identifier isEqualToString:NSToolbarFlexibleSpaceItemIdentifier];
}

static BOOL PearsToolbarIdentifierIsFixedSpace(NSString *identifier)
{
    return [identifier isEqualToString:NSToolbarSpaceItemIdentifier];
}

static BOOL PearsToolbarIdentifierIsSeparator(NSString *identifier)
{
    return [identifier isEqualToString:@"NSToolbarSeparatorItem"];
}

static double PearsToolbarItemWidth(NSToolbarItem *item)
{
    NSString *identifier = item.itemIdentifier;
    if (PearsToolbarIdentifierIsFlexibleSpace(identifier))
        return item.minSize.width;
    if (PearsToolbarIdentifierIsFixedSpace(identifier))
        return fmax(24.0, item.minSize.width);
    if (PearsToolbarIdentifierIsSeparator(identifier))
        return fmax(1.0, item.minSize.width);

    double width = item.view != nil ? NSWidth(item.view.frame) : 0.0;
    if (!isfinite(width) || width <= 0.0) {
        NSString *label = item.label.length > 0 ? item.label : item.title;
        width = label.length > 0 ? (double)label.length * 7.0 + 28.0 : 32.0;
        if (item.image != nil && width < 32.0)
            width = 32.0;
    }
    NSSize minimum = item.minSize;
    NSSize maximum = item.maxSize;
    if (isfinite(maximum.width) && maximum.width > 0.0 && maximum.width < width)
        width = maximum.width;
    if (isfinite(minimum.width) && minimum.width > width)
        width = minimum.width;
    return fmax(0.0, width);
}

@protocol PearsToolbarValidation
- (BOOL)validateToolbarItem:(NSToolbarItem *)item;
- (BOOL)validateUserInterfaceItem:(id)item;
@end

static NSMapTable *PearsToolbarTargets(void)
{
    @synchronized ([NSToolbarItem class]) {
        if (PearsToolbarItemTargets == nil)
            PearsToolbarItemTargets = [NSMapTable weakToWeakObjectsMapTable];
        return PearsToolbarItemTargets;
    }
}

static id PearsToolbarDelegateCall(NSToolbar *toolbar, SEL selector)
{
    id delegate = toolbar.delegate;
    if (delegate == nil || ![delegate respondsToSelector:selector])
        return nil;
    id<NSToolbarDelegate> typedDelegate = delegate;
    if (selector == @selector(toolbarAllowedItemIdentifiers:))
        return [typedDelegate toolbarAllowedItemIdentifiers:toolbar];
    if (selector == @selector(toolbarDefaultItemIdentifiers:))
        return [typedDelegate toolbarDefaultItemIdentifiers:toolbar];
    if (selector == @selector(toolbarSelectableItemIdentifiers:))
        return [typedDelegate toolbarSelectableItemIdentifiers:toolbar];
    return nil;
}

static BOOL PearsToolbarDelegateAllows(NSToolbar *toolbar, NSString *identifier,
                                       long long index)
{
    id delegate = toolbar.delegate;
    if (delegate == nil)
        return YES;
    SEL canInsert = @selector(toolbar:itemIdentifier:canBeInsertedAtIndex:);
    if ([delegate respondsToSelector:canInsert]) {
        id<NSToolbarDelegate> typedDelegate = delegate;
        if (![typedDelegate toolbar:toolbar itemIdentifier:identifier
                 canBeInsertedAtIndex:(NSInteger)index])
            return NO;
    }
    NSArray *allowed = PearsToolbarDelegateCall(
        toolbar, @selector(toolbarAllowedItemIdentifiers:));
    return ![allowed isKindOfClass:[NSArray class]] ||
        [allowed containsObject:identifier];
}

static NSToolbarItem *PearsToolbarItemForIdentifier(NSToolbar *toolbar,
                                                     NSString *identifier,
                                                     BOOL willBeInserted)
{
    id delegate = toolbar.delegate;
    SEL factory = @selector(toolbar:itemForItemIdentifier:willBeInsertedIntoToolbar:);
    if (delegate != nil && [delegate respondsToSelector:factory]) {
        id<NSToolbarDelegate> typedDelegate = delegate;
        id item = [typedDelegate toolbar:toolbar itemForItemIdentifier:identifier
            willBeInsertedIntoToolbar:willBeInserted];
        if ([item isKindOfClass:[NSToolbarItem class]]) {
            NSToolbarItem *toolbarItem = item;
            if ([toolbarItem.itemIdentifier isEqualToString:identifier])
                return toolbarItem;
        }
    }
    return [[NSToolbarItem alloc] initWithItemIdentifier:identifier];
}

static NSToolbarItem *PearsToolbarExistingItem(NSToolbar *toolbar,
                                                NSString *identifier)
{
    NSArray *identifiers = toolbar.itemIdentifiers;
    NSUInteger index = [identifiers indexOfObject:identifier];
    NSArray *items = toolbar.items;
    if (index == NSNotFound || index >= items.count)
        return nil;
    return [items objectAtIndex:index];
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
    while (_currentItems.count > 0)
        [self removeItemAtIndex:(long long)_currentItems.count - 1];
    for (id identifier in [identifiers copy] ?: @[])
        [self insertItemWithItemIdentifier:identifier
                                  atIndex:(long long)_currentItems.count];
    PearsToolbarSaveIfNeeded(self);
}
- (NSString *)selectedItemIdentifier { return _selectedItemIdentifier; }
- (void)setSelectedItemIdentifier:(NSString *)identifier
{
    _selectedItemIdentifier = [identifier copy];
    PearsToolbarSaveIfNeeded(self);
}
- (signed char)allowsUserCustomization
{
    return (signed char)_tbFlags.allowsUserCustomization;
}
- (void)setAllowsUserCustomization:(signed char)enabled
{
    _tbFlags.allowsUserCustomization = enabled != 0;
}
- (signed char)allowsDisplayModeCustomization
{
    return (signed char)_tbFlags.allowsDisplayModeCustomization;
}
- (void)setAllowsDisplayModeCustomization:(signed char)enabled
{
    _tbFlags.allowsDisplayModeCustomization = enabled != 0;
}
- (signed char)autosavesConfiguration
{
    return (signed char)_tbFlags.autosavesUsingIdentifier;
}
- (void)setAutosavesConfiguration:(signed char)enabled
{
    BOOL shouldSave = enabled != 0;
    if (_tbFlags.autosavesUsingIdentifier == shouldSave)
        return;
    _tbFlags.autosavesUsingIdentifier = shouldSave;
    if (!shouldSave)
        return;
    // TODO: observe synchronized defaults and apply cross-process changes.
    if (![self setConfigurationUsingName:self.identifier])
        [self saveConfigurationUsingName:self.identifier];
}
- (NSString *)_configurationAutosaveName
{
    return self.identifier;
}
- (NSDictionary *)configurationDictionary
{
    NSMutableDictionary *configuration = [NSMutableDictionary dictionary];
    configuration[@"itemIdentifiers"] = self.itemIdentifiers;
    if (_selectedItemIdentifier != nil)
        configuration[@"selectedItemIdentifier"] = _selectedItemIdentifier;
    return [configuration copy];
}
- (void)saveConfigurationUsingName:(NSString *)name
{
    NSString *key = PearsToolbarConfigurationDefaultsKey(name);
    if (key == nil)
        return;
    [[NSUserDefaults standardUserDefaults] setObject:self.configurationDictionary
                                               forKey:key];
}
- (signed char)setConfigurationUsingName:(NSString *)name
{
    NSString *key = PearsToolbarConfigurationDefaultsKey(name);
    NSDictionary *configuration = key == nil ? nil :
        [[NSUserDefaults standardUserDefaults] dictionaryForKey:key];
    NSArray *identifiers = configuration[@"itemIdentifiers"];
    if (![identifiers isKindOfClass:[NSArray class]])
        return 0;
    for (id identifier in identifiers)
        if (![identifier isKindOfClass:[NSString class]])
            return 0;

    objc_setAssociatedObject(self, &PearsToolbarApplyingConfigurationKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.itemIdentifiers = identifiers;
    id selectedIdentifier = configuration[@"selectedItemIdentifier"];
    self.selectedItemIdentifier =
        [selectedIdentifier isKindOfClass:[NSString class]] &&
        [_currentItemIdentifiers containsObject:selectedIdentifier] ?
            selectedIdentifier : nil;
    objc_setAssociatedObject(self, &PearsToolbarApplyingConfigurationKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return 1;
}
- (NSArray *)visibleItems
{
    NSMutableArray *visible = [[NSMutableArray alloc] init];
    NSMutableArray *clipped = [[NSMutableArray alloc] init];
    for (NSToolbarItem *item in _currentItems)
        if (!item.isHidden)
            [visible addObject:item];

    NSNumber *availableWidthValue = objc_getAssociatedObject(
        self, &PearsToolbarAvailableWidthKey);
    double availableWidth = availableWidthValue == nil ? INFINITY :
        availableWidthValue.doubleValue;
    if (isfinite(availableWidth)) {
        while (visible.count > 0) {
            double usedWidth = 0.0;
            for (NSToolbarItem *item in visible)
                usedWidth += PearsToolbarItemWidth(item);
            if (usedWidth <= availableWidth)
                break;

            NSUInteger candidateIndex = NSNotFound;
            long long lowestPriority = LLONG_MAX;
            for (NSUInteger index = 0; index < visible.count; index++) {
                NSToolbarItem *item = [visible objectAtIndex:index];
                if (PearsToolbarIdentifierIsFlexibleSpace(item.itemIdentifier))
                    continue;
                long long priority = item.visibilityPriority;
                if (candidateIndex == NSNotFound || priority < lowestPriority ||
                    priority == lowestPriority) {
                    candidateIndex = index;
                    lowestPriority = priority;
                }
            }
            if (candidateIndex == NSNotFound)
                break;
            [clipped addObject:[visible objectAtIndex:candidateIndex]];
            [visible removeObjectAtIndex:candidateIndex];
        }
    }
    if (clipped.count > 1) {
        NSMutableArray *orderedClipped = [[NSMutableArray alloc] init];
        for (NSToolbarItem *item in _currentItems)
            if ([clipped containsObject:item])
                [orderedClipped addObject:item];
        clipped = orderedClipped;
    }
    objc_setAssociatedObject(self, &PearsToolbarClippedItemsKey, [clipped copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return [visible copy];
}
- (void)pearsSetAvailableWidth:(double)width
{
    if (isnan(width) || width < 0.0) {
        objc_setAssociatedObject(self, &PearsToolbarAvailableWidthKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    objc_setAssociatedObject(self, &PearsToolbarAvailableWidthKey, @(width),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSArray *)pearsClippedItems
{
    (void)self.visibleItems;
    return objc_getAssociatedObject(self, &PearsToolbarClippedItemsKey) ?: @[];
}
- (BOOL)pearsHasOverflowItems
{
    return self.pearsClippedItems.count != 0;
}
- (NSArray *)_allowedItemIdentifiers
{
    NSArray *identifiers = PearsToolbarDelegateCall(
        self, @selector(toolbarAllowedItemIdentifiers:));
    return [identifiers isKindOfClass:[NSArray class]] ? [identifiers copy] :
        [_currentItemIdentifiers copy];
}
- (NSArray *)_defaultItems
{
    NSArray *identifiers = PearsToolbarDelegateCall(
        self, @selector(toolbarDefaultItemIdentifiers:));
    if (![identifiers isKindOfClass:[NSArray class]])
        return [_currentItems copy];
    NSMutableArray *items = [[NSMutableArray alloc] init];
    for (id identifier in identifiers) {
        if (![identifier isKindOfClass:[NSString class]])
            continue;
        NSToolbarItem *item = PearsToolbarExistingItem(self, identifier) ?:
            PearsToolbarItemForIdentifier(self, identifier, NO);
        [items addObject:item];
    }
    return items;
}
- (NSArray *)_selectableItems
{
    NSArray *identifiers = PearsToolbarDelegateCall(
        self, @selector(toolbarSelectableItemIdentifiers:));
    if (![identifiers isKindOfClass:[NSArray class]])
        return [self visibleItems];
    NSMutableArray *items = [[NSMutableArray alloc] init];
    for (NSToolbarItem *item in _currentItems)
        if ([identifiers containsObject:item.itemIdentifier])
            [items addObject:item];
    return items;
}
- (void)insertItemWithItemIdentifier:(NSString *)identifier atIndex:(long long)index
{
    if (!identifier || [_currentItemIdentifiers containsObject:identifier]) return;
    if (index < 0) index = 0;
    if ((NSUInteger)index > _currentItems.count) index = (long long)_currentItems.count;
    if (!PearsToolbarDelegateAllows(self, identifier, index))
        return;
    NSToolbarItem *item = PearsToolbarItemForIdentifier(self, identifier, YES);
    [item _setToolbar:self];
    [_currentItems insertObject:item atIndex:(NSUInteger)index];
    [_currentItemIdentifiers insertObject:[identifier copy] atIndex:(NSUInteger)index];
    PearsToolbarSaveIfNeeded(self);
}
- (void)validateVisibleItems
{
    SEL validateToolbarItem = @selector(validateToolbarItem:);
    SEL validateUserInterfaceItem = @selector(validateUserInterfaceItem:);
    for (NSToolbarItem *item in self.visibleItems) {
        if (item.target == nil)
            continue;
        id target = item.target;
        SEL selector = [target respondsToSelector:validateToolbarItem] ?
            validateToolbarItem : validateUserInterfaceItem;
        if (![target respondsToSelector:selector])
            continue;
        id<PearsToolbarValidation> validator = target;
        item.enabled = selector == validateToolbarItem ?
            [validator validateToolbarItem:item] :
            [validator validateUserInterfaceItem:item];
    }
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
    PearsToolbarSaveIfNeeded(self);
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
- (NSSize)minSize { return NSMakeSize(_minSize.width, _minSize.height); }
- (void)setMinSize:(NSSize)size
{
    _minSize.width = isfinite(size.width) ? fmax(0.0, size.width) : 0.0;
    _minSize.height = isfinite(size.height) ? fmax(0.0, size.height) : 0.0;
}
- (NSSize)maxSize { return NSMakeSize(_maxSize.width, _maxSize.height); }
- (void)setMaxSize:(NSSize)size
{
    _maxSize.width = isfinite(size.width) ? fmax(0.0, size.width) : 0.0;
    _maxSize.height = isfinite(size.height) ? fmax(0.0, size.height) : 0.0;
}
- (long long)visibilityPriority
{
    NSNumber *priority = objc_getAssociatedObject(self,
        &PearsToolbarItemVisibilityPriorityKey);
    return priority == nil ? 0 : priority.longLongValue;
}
- (void)setVisibilityPriority:(long long)priority
{
    objc_setAssociatedObject(self, &PearsToolbarItemVisibilityPriorityKey, @(priority),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (signed char)isHidden { return _tbiFlags.hidden; }
- (void)setHidden:(signed char)hidden { _tbiFlags.hidden = hidden != 0; }
- (signed char)isVisible
{
    if (_tbiFlags.hidden)
        return 0;
    NSToolbar *toolbar = self.toolbar;
    return toolbar == nil || [toolbar.visibleItems containsObject:self];
}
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
