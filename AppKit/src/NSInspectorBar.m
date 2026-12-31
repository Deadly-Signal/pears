// SPDX-License-Identifier: MIT
#import <AppKit/NSInspectorBar.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNotification.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char PearsInspectorVisibleKey;
static char PearsInspectorSeparatorKey;
static char PearsInspectorSelectionKey;
static char PearsInspectorAccessoryKey;
static char PearsInspectorModeKey;
static NSString * const PearsInspectorSelectionDidChangeNotification = @"NSInspectorBarSelectionDidChangeNotification";

@implementation NSInspectorBar
+ (id)_sharedSpacerItem { return [NSInspectorBarItem separatorItem]; }
+ (Class)standardItemControllerClass { return Nil; }
// TODO: Supply the Tahoe text-item controller identifiers and real controller class.
+ (NSArray *)standardTextItemIdentifiers { return @[]; }

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _items = @[];
        _defaultItems = @[];
        _defaultItemIdentifiers = @[];
        _identifiers = @[];
        _itemTable = [[NSMutableDictionary alloc] init];
    }
    return self;
}

- (NSArray *)items { return _items ?: @[]; }
- (NSArray *)defaultItemIdentifiers { return _defaultItemIdentifiers ?: @[]; }
- (void)setDefaultItemIdentifiers:(NSArray *)identifiers
{
    _defaultItemIdentifiers = [identifiers copy] ?: @[];
    [self _update];
}
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (id)client { return _client; }
- (void)setClient:(id)client { _client = client; }
- (NSWindow *)window { return _documentWindow; }
- (void)_setWindow:(NSWindow *)window { _documentWindow = window; }
- (BOOL)isVisible
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsInspectorVisibleKey);
    return value == nil ? (_flags._visible != 0) : value.boolValue;
}
- (void)setVisible:(BOOL)visible
{
    BOOL changed = self.isVisible != visible;
    _flags._visible = visible ? 1 : 0;
    objc_setAssociatedObject(self, &PearsInspectorVisibleKey, @(visible), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (changed && [_delegate respondsToSelector:@selector(inspectorBar:didChangeVisible:)])
        [_delegate inspectorBar:self didChangeVisible:visible];
    if (visible && _documentWindow != nil) [_documentWindow orderFront:nil];
    else if (!visible && _documentWindow != nil) [_documentWindow orderOut:nil];
}
- (BOOL)showsBaselineSeparator
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsInspectorSeparatorKey);
    return value == nil ? (_flags._baselineSeparator != 0) : value.boolValue;
}
- (void)setShowsBaselineSeparator:(BOOL)value
{
    _flags._baselineSeparator = value ? 1 : 0;
    objc_setAssociatedObject(self, &PearsInspectorSeparatorKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _update];
}
- (NSInspectorBarItem *)selectedItem { return objc_getAssociatedObject(self, &PearsInspectorSelectionKey); }
- (void)setSelectedItem:(NSInspectorBarItem *)item
{
    NSInspectorBarItem *oldItem = self.selectedItem;
    if (oldItem == item) return;
    objc_setAssociatedObject(self, &PearsInspectorSelectionKey, item, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([_delegate respondsToSelector:@selector(inspectorBar:didSelectItem:)])
        [_delegate inspectorBar:self didSelectItem:item];
    [[NSNotificationCenter defaultCenter] postNotificationName:PearsInspectorSelectionDidChangeNotification object:self];
}
- (NSView *)accessoryView { return objc_getAssociatedObject(self, &PearsInspectorAccessoryKey); }
- (void)setAccessoryView:(NSView *)view
{
    objc_setAssociatedObject(self, &PearsInspectorAccessoryKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _update];
}
- (NSUInteger)mode
{
    return [objc_getAssociatedObject(self, &PearsInspectorModeKey) unsignedIntegerValue];
}
- (void)setMode:(NSUInteger)mode
{
    objc_setAssociatedObject(self, &PearsInspectorModeKey, @(mode), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _update];
}
- (BOOL)performKeyEquivalent:(id)event
{
    SEL selector = sel_registerName("charactersIgnoringModifiers");
    if (![event respondsToSelector:selector]) return NO;
    NSString *characters = ((id (*)(id, SEL))objc_msgSend)(event, selector);
    if ([characters isEqualToString:@"\t"]) {
        NSArray *items = self.items;
        if (items.count == 0) return NO;
        NSUInteger index = [items indexOfObjectIdenticalTo:self.selectedItem];
        index = index == NSNotFound ? 0 : (index + 1) % items.count;
        [self setSelectedItem:items[index]];
        return YES;
    }
    return NO;
}
- (id)itemForIdentifier:(NSString *)identifier { return [_itemTable objectForKey:identifier]; }
- (void)_update
{
    NSMutableArray *items = [NSMutableArray array];
    NSMutableDictionary *table = [NSMutableDictionary dictionary];
    for (id identifier in self.defaultItemIdentifiers) {
        NSInspectorBarItem *item = [self itemForIdentifier:identifier];
        if (item == nil)
            item = [[NSInspectorBarItem alloc] initWithIdentifier:identifier controller:nil];
        [item _setInspectorBar:self];
        if (item.isVisible) [items addObject:item];
        if (item.identifier != nil) [table setObject:item forKey:item.identifier];
    }
    _items = [items copy];
    _itemTable = table;
    _identifiers = self.defaultItemIdentifiers;
}
- (id)convertAttributes:(id)attributes { return attributes; }
- (id)convertFont:(id)font { return font; }
- (void)inspectorBarViewDidLoad:(id)view { _inspectorBarView = view; }
@end
