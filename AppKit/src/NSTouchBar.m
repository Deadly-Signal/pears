// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSTouchBarCustomizableConfiguration.h>
#import <objc/runtime.h>

static char PBAllowed, PBRequired, PBDefaults, PBCustomID, PBEscapeID, PBEscape, PBMutableItems;
static char PBCustomDefaults, PBLayoutDirection, PBSuppressesLess, PBSuppressesMore;
NSString * const NSTouchBarItemIdentifierOtherItemsProxy = @"NSTouchBarItemIdentifierOtherItemsProxy";

static id PBGet(id object, const void *key) { return objc_getAssociatedObject(object, key); }
static void PBSet(id object, const void *key, id value) {
    objc_setAssociatedObject(object, key, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSTouchBar
- (instancetype)init {
    if ((self = [super init])) {
        _itemCache = [[NSMutableDictionary alloc] init];
        PBSet(self, &PBMutableItems, [[NSMutableArray alloc] init]);
    }
    return self;
}
- (NSString *)customizationIdentifier { return PBGet(self, &PBCustomID); }
- (void)setCustomizationIdentifier:(NSString *)value { PBSet(self, &PBCustomID, [value copy]); }
- (NSArray *)customizationAllowedItemIdentifiers { return PBGet(self, &PBAllowed); }
- (void)setCustomizationAllowedItemIdentifiers:(NSArray *)value { PBSet(self, &PBAllowed, [value copy]); }
- (NSArray *)customizationRequiredItemIdentifiers { return PBGet(self, &PBRequired); }
- (void)setCustomizationRequiredItemIdentifiers:(NSArray *)value { PBSet(self, &PBRequired, [value copy]); }
- (NSArray *)defaultItemIdentifiers { return PBGet(self, &PBDefaults); }
- (void)setDefaultItemIdentifiers:(NSArray *)value { PBSet(self, &PBDefaults, [value copy]); }
- (NSArray *)customizationDefaultItemIdentifiers { return PBGet(self, &PBCustomDefaults) ?: self.defaultItemIdentifiers; }
- (void)setCustomizationDefaultItemIdentifiers:(NSArray *)value { PBSet(self, &PBCustomDefaults, [value copy]); }
- (NSArray *)defaultItems {
    NSMutableArray *result = [[NSMutableArray alloc] init];
    for (NSString *identifier in self.defaultItemIdentifiers ?: @[]) {
        id item = [self itemForIdentifier:identifier];
        if (item != nil) [result addObject:item];
    }
    return result;
}
- (void)setDefaultItems:(NSArray *)items {
    NSMutableArray *identifiers = [[NSMutableArray alloc] init];
    for (id item in items) {
        NSString *identifier = [item respondsToSelector:@selector(identifier)] ? [item identifier] : nil;
        if (identifier != nil) [identifiers addObject:identifier];
    }
    self.defaultItemIdentifiers = identifiers;
}
- (void)setItemIdentifiers:(NSArray *)identifiers { self.defaultItemIdentifiers = identifiers; }
- (NSTouchBarCustomizableConfiguration *)configuration {
    NSTouchBarCustomizableConfiguration *configuration =
        [[NSTouchBarCustomizableConfiguration alloc] initWithIdentifier:self.customizationIdentifier];
    configuration.defaultItemIdentifiers = self.customizationDefaultItemIdentifiers;
    configuration.allowedItemIdentifiers = self.customizationAllowedItemIdentifiers;
    configuration.requiredItemIdentifiers = self.customizationRequiredItemIdentifiers;
    return configuration;
}
- (signed char)suppressesLessFocusedBars { return [PBGet(self, &PBSuppressesLess) boolValue]; }
- (void)setSuppressesLessFocusedBars:(signed char)value { PBSet(self, &PBSuppressesLess, @(value != 0)); }
- (signed char)suppressesMoreFocusedBars { return [PBGet(self, &PBSuppressesMore) boolValue]; }
- (void)setSuppressesMoreFocusedBars:(signed char)value { PBSet(self, &PBSuppressesMore, @(value != 0)); }
- (signed char)isSuppressedByLessFocusedTouchBars { return 0; }
- (signed char)isSuppressedByMoreFocusedTouchBars { return 0; }
- (long long)touchBarLayoutDirection { return [PBGet(self, &PBLayoutDirection) longLongValue]; }
- (void)setTouchBarLayoutDirection:(long long)value { PBSet(self, &PBLayoutDirection, @(value)); }
- (NSString *)principalItemIdentifier { return _principalItemIdentifier; }
- (void)setPrincipalItemIdentifier:(NSString *)value { _principalItemIdentifier = [value copy]; }
- (NSString *)escapeKeyReplacementItemIdentifier { return PBGet(self, &PBEscapeID); }
- (void)setEscapeKeyReplacementItemIdentifier:(NSString *)value { PBSet(self, &PBEscapeID, [value copy]); }
- (id)escapeKeyReplacementItem { return PBGet(self, &PBEscape); }
- (void)setEscapeKeyReplacementItem:(id)value { PBSet(self, &PBEscape, value); }
- (NSSet *)templateItems { return _templateItems; }
- (void)setTemplateItems:(NSSet *)value { _templateItems = [value copy]; [_itemCache removeAllObjects]; }
- (id<NSTouchBarDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSTouchBarDelegate>)value { _delegate = value; }
- (BOOL)isVisible { return _visibilityCount > 0; }
- (NSArray *)items {
    NSArray *explicitItems = PBGet(self, &PBMutableItems);
    if ([explicitItems count] != 0 || [self defaultItemIdentifiers] == nil) return [explicitItems copy];
    NSMutableArray *resolved = [[NSMutableArray alloc] init];
    for (NSString *identifier in [self defaultItemIdentifiers]) {
        id item = [self itemForIdentifier:identifier];
        if (item != nil) [resolved addObject:item];
    }
    return resolved;
}
- (NSArray *)itemIdentifiers {
    NSMutableArray *result = [[NSMutableArray alloc] init];
    for (id item in [self items]) if ([item identifier] != nil) [result addObject:[item identifier]];
    return result;
}
- (id)itemForIdentifier:(NSString *)identifier {
    if (identifier == nil) return nil;
    id cached = [_itemCache objectForKey:identifier];
    if (cached != nil) return cached;
    for (id item in _templateItems) {
        if ([[item identifier] isEqual:identifier]) { [_itemCache setObject:item forKey:identifier]; return item; }
    }
    id item = [_delegate respondsToSelector:@selector(touchBar:makeItemForIdentifier:)] ?
        [_delegate touchBar:self makeItemForIdentifier:identifier] : nil;
    if (item != nil && [[item identifier] isEqual:identifier]) [_itemCache setObject:item forKey:identifier];
    return item;
}
- (void)addItem:(id)item { [self insertItem:item atIndex:(NSInteger)[[self items] count]]; }
- (void)insertItem:(id)item atIndex:(NSInteger)index {
    if (item == nil || [item identifier] == nil) return;
    NSMutableArray *items = PBGet(self, &PBMutableItems);
    for (id existing in items) if ([[existing identifier] isEqual:[item identifier]]) return;
    if (index < 0 || (NSUInteger)index > [items count]) index = (NSInteger)[items count];
    [items insertObject:item atIndex:(NSUInteger)index];
    [_itemCache setObject:item forKey:[item identifier]];
}
- (void)removeItemAtIndex:(NSInteger)index {
    NSMutableArray *items = PBGet(self, &PBMutableItems);
    if (index < 0 || (NSUInteger)index >= [items count]) return;
    id item = [items objectAtIndex:(NSUInteger)index];
    [_itemCache removeObjectForKey:[item identifier]];
    [items removeObjectAtIndex:(NSUInteger)index];
}
- (void)removeItem:(id)item {
    NSInteger index = (NSInteger)[[self items] indexOfObjectIdenticalTo:item];
    if (index >= 0) [self removeItemAtIndex:index];
}
+ (instancetype)touchBarWithItems:(NSArray *)items {
    NSTouchBar *bar = [[self alloc] init];
    [bar setDefaultItems:items];
    return bar;
}
+ (instancetype)touchBarWithDelegate:(id<NSTouchBarDelegate>)delegate itemIdentifiers:(NSArray *)identifiers {
    NSTouchBar *bar = [[self alloc] init];
    bar.delegate = delegate;
    bar.defaultItemIdentifiers = identifiers;
    return bar;
}
+ (instancetype)touchBarWithDelegate:(id<NSTouchBarDelegate>)delegate
             customizationIdentifier:(NSString *)customizationIdentifier
               defaultItemIdentifiers:(NSArray *)identifiers
              allowedItemIdentifiers:(NSArray *)allowedIdentifiers {
    NSTouchBar *bar = [self touchBarWithDelegate:delegate itemIdentifiers:identifiers];
    bar.customizationIdentifier = customizationIdentifier;
    bar.customizationAllowedItemIdentifiers = allowedIdentifiers;
    return bar;
}
+ (instancetype)userDefinedTouchBar {
    // TODO: User customization storage is provided by AppKit services not implemented here.
    return nil;
}
+ (void)resetUserDefinedTouchBar {
    // TODO: Clear persisted customization once the AppKit customization store exists.
}
- (void)_resetCustomization {
    // TODO: Reset persisted user-defined item ordering when customization storage exists.
    [self->_itemCache removeAllObjects];
}
- (double)minWidthGivenVisualCenterX:(double)x {
    (void)x;
    double width = 0.0;
    NSUInteger count = 0;
    for (id item in self.items) {
        NSView *view = [item respondsToSelector:@selector(view)] ? [item view] : nil;
        NSSize preferred = view != nil ? view.fittingSize : NSZeroSize;
        width += MAX(0.0, preferred.width);
        count++;
    }
    return width + (count > 1 ? 8.0 * (double)(count - 1) : 0.0);
}
@end
