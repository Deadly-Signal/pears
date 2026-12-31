// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PBAllowed, PBRequired, PBDefaults, PBCustomID, PBEscapeID, PBEscape, PBMutableItems;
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
@end
