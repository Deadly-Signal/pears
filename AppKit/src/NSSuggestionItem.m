// SPDX-License-Identifier: MIT
#import <AppKit/NSSuggestionItem.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSNumber.h>

@implementation NSSuggestionItem
- (instancetype)initWithRepresentedValue:(id)value title:(NSString *)title { return [self initWithRepresentedObject:value title:title]; }
- (instancetype)initWithRepresentedValue:(id)value attributedTitle:(NSAttributedString *)title { return [self initWithRepresentedObject:value attributedTitle:title]; }
- (instancetype)initWithRepresentedObject:(id)object title:(NSString *)title {
    return [self initWithRepresentedObject:object attributedTitle:title ? [[NSAttributedString alloc] initWithString:title] : nil];
}
- (instancetype)initWithRepresentedObject:(id)object attributedTitle:(NSAttributedString *)title {
    self = [super init];
    if (self) { _representedObject = [object copy]; _attributedTitle = [title copy]; }
    return self;
}
- (id)representedObject { return _representedObject; }
- (void)setRepresentedObject:(id)value { _representedObject = [value copy]; }
- (NSAttributedString *)attributedTitle { return _attributedTitle; }
- (void)setAttributedTitle:(NSAttributedString *)value { _attributedTitle = [value copy]; }
- (NSString *)title { return _attributedTitle.string; }
- (void)setTitle:(NSString *)value { self.attributedTitle = value ? [[NSAttributedString alloc] initWithString:value] : nil; }
- (NSAttributedString *)attributedSecondaryTitle { return _attributedSecondaryTitle; }
- (void)setAttributedSecondaryTitle:(NSAttributedString *)value { _attributedSecondaryTitle = [value copy]; }
- (NSString *)secondaryTitle { return _attributedSecondaryTitle.string; }
- (void)setSecondaryTitle:(NSString *)value { self.attributedSecondaryTitle = value ? [[NSAttributedString alloc] initWithString:value] : nil; }
- (NSString *)toolTip { return _toolTip; }
- (void)setToolTip:(NSString *)value { _toolTip = [value copy]; }
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)value { _image = [value copy]; }
- (id)copyWithZone:(NSZone *)zone {
    NSSuggestionItem *copy = [[[self class] allocWithZone:zone] initWithRepresentedObject:_representedObject attributedTitle:_attributedTitle];
    copy->_attributedSecondaryTitle = [_attributedSecondaryTitle copy];
    copy->_toolTip = [_toolTip copy];
    copy->_image = [_image copy];
    return copy;
}
- (BOOL)isEqual:(id)object {
    if (object == self) return YES;
    if (![object isKindOfClass:[NSSuggestionItem class]]) return NO;
    NSSuggestionItem *other = object;
    return ((_representedObject == other->_representedObject) || [_representedObject isEqual:other->_representedObject]) &&
        ((_attributedTitle == other->_attributedTitle) || [_attributedTitle isEqual:other->_attributedTitle]) &&
        ((_attributedSecondaryTitle == other->_attributedSecondaryTitle) || [_attributedSecondaryTitle isEqual:other->_attributedSecondaryTitle]) &&
        ((_toolTip == other->_toolTip) || [_toolTip isEqual:other->_toolTip]) &&
        ((_image == other->_image) || [_image isEqual:other->_image]);
}
- (NSUInteger)hash { id object = _representedObject; return [object hash] ^ _attributedTitle.hash ^ _attributedSecondaryTitle.hash ^ _toolTip.hash ^ _image.hash; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %p; title=%@; representedObject=%@>", NSStringFromClass(self.class), self, self.title, _representedObject]; }
@end

@implementation NSSuggestionItemSection
- (instancetype)init { return [self initWithTitle:nil items:nil]; }
- (instancetype)initWithItems:(NSArray *)items { return [self initWithTitle:nil items:items]; }
- (instancetype)initWithTitle:(NSString *)title items:(NSArray *)items {
    self = [super init];
    if (self) { _title = [title copy]; _items = [items copy] ?: @[]; }
    return self;
}
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value { _title = [value copy]; }
- (NSArray *)items { return _items; }
- (void)setItems:(NSArray *)value { _items = [value copy] ?: @[]; }
- (id)copyWithZone:(NSZone *)zone { return [[[self class] allocWithZone:zone] initWithTitle:_title items:_items]; }
- (BOOL)isEqual:(id)object {
    if (object == self) return YES;
    if (![object isKindOfClass:[NSSuggestionItemSection class]]) return NO;
    NSSuggestionItemSection *other = object;
    return ((_title == other->_title) || [_title isEqual:other->_title]) && [_items isEqual:other->_items];
}
- (NSUInteger)hash { return _title.hash ^ _items.hash; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %p; title=%@; items=%@>", NSStringFromClass(self.class), self, _title, _items]; }
@end

@implementation NSSuggestionItemResponse
- (instancetype)init { return [self initWithItemSections:nil]; }
- (instancetype)initWithItemSections:(NSArray *)sections {
    self = [super init];
    if (self) _itemSections = [sections copy] ?: @[];
    return self;
}
- (instancetype)initWithItems:(NSArray *)items {
    NSSuggestionItemSection *section = [[NSSuggestionItemSection alloc] initWithItems:items];
    return [self initWithItemSections:@[section]];
}
- (NSArray *)itemSections { return _itemSections; }
- (void)setItemSections:(NSArray *)value { _itemSections = [value copy] ?: @[]; }
- (long long)phase { return _phase; }
- (void)setPhase:(long long)value { _phase = value; }
- (long long)preferredHighlight { return _preferredHighlight; }
- (void)setPreferredHighlight:(long long)value { _preferredHighlight = value; }
- (id)copyWithZone:(NSZone *)zone {
    NSSuggestionItemResponse *copy = [[[self class] allocWithZone:zone] initWithItemSections:_itemSections];
    copy->_phase = _phase;
    copy->_preferredHighlight = _preferredHighlight;
    return copy;
}
- (BOOL)isEqual:(id)object {
    if (object == self) return YES;
    if (![object isKindOfClass:[NSSuggestionItemResponse class]]) return NO;
    NSSuggestionItemResponse *other = object;
    return _phase == other->_phase && _preferredHighlight == other->_preferredHighlight && [_itemSections isEqual:other->_itemSections];
}
- (NSUInteger)hash { return _itemSections.hash ^ (NSUInteger)_phase ^ (NSUInteger)_preferredHighlight; }
@end
