// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarCustomizableConfiguration.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSSet.h>

@implementation NSTouchBarCustomizableConfiguration
- (instancetype)init { return [self initWithIdentifier:nil]; }
- (instancetype)initWithIdentifier:(NSString *)identifier {
    if ((self = [super init])) _identifier = [identifier copy];
    return self;
}
- (NSString *)identifier { return _identifier; }
- (void)setIdentifier:(NSString *)value { _identifier = [value copy]; }
- (NSArray *)defaultItemIdentifiers { return _defaultItemIdentifiers; }
- (void)setDefaultItemIdentifiers:(NSArray *)value { _defaultItemIdentifiers = [value copy]; }
- (NSArray *)allowedItemIdentifiers { return _allowedItemIdentifiers; }
- (void)setAllowedItemIdentifiers:(NSArray *)value { _allowedItemIdentifiers = [value copy]; }
- (NSArray *)requiredItemIdentifiers { return _requiredItemIdentifiers; }
- (void)setRequiredItemIdentifiers:(NSArray *)value { _requiredItemIdentifiers = [value copy]; }
- (NSArray *)_customizedItemIdentifiers { return _customizedItemIdentifiers; }
- (void)_setCustomizedItemIdentifiers:(NSArray *)value { _customizedItemIdentifiers = [value copy]; }
- (NSArray *)presentedItemIdentifiers {
    NSArray *order = _customizedItemIdentifiers ?: _defaultItemIdentifiers ?: @[];
    if (_allowedItemIdentifiers == nil) return [order copy];
    NSMutableArray *result = [[NSMutableArray alloc] init];
    NSSet *allowed = [NSSet setWithArray:_allowedItemIdentifiers];
    for (id identifier in order)
        if ([allowed containsObject:identifier] || [_requiredItemIdentifiers containsObject:identifier])
            [result addObject:identifier];
    for (id identifier in _requiredItemIdentifiers)
        if (![result containsObject:identifier]) [result addObject:identifier];
    return result;
}
- (void)_resetCustomization { _customizedItemIdentifiers = nil; }
- (id)copyWithZone:(NSZone *)zone {
    (void)zone;
    NSTouchBarCustomizableConfiguration *copy = [[[self class] alloc] initWithIdentifier:_identifier];
    copy.defaultItemIdentifiers = _defaultItemIdentifiers;
    copy.allowedItemIdentifiers = _allowedItemIdentifiers;
    copy.requiredItemIdentifiers = _requiredItemIdentifiers;
    copy._customizedItemIdentifiers = _customizedItemIdentifiers;
    return copy;
}
- (BOOL)isEqual:(id)object {
    if (object == self) return YES;
    if (![object isKindOfClass:[NSTouchBarCustomizableConfiguration class]]) return NO;
    NSTouchBarCustomizableConfiguration *other = object;
    return ((_identifier == other.identifier) || [_identifier isEqual:other.identifier]) &&
        ((_defaultItemIdentifiers == other.defaultItemIdentifiers) || [_defaultItemIdentifiers isEqual:other.defaultItemIdentifiers]) &&
        ((_allowedItemIdentifiers == other.allowedItemIdentifiers) || [_allowedItemIdentifiers isEqual:other.allowedItemIdentifiers]) &&
        ((_requiredItemIdentifiers == other.requiredItemIdentifiers) || [_requiredItemIdentifiers isEqual:other.requiredItemIdentifiers]) &&
        ((_customizedItemIdentifiers == other._customizedItemIdentifiers) || [_customizedItemIdentifiers isEqual:other._customizedItemIdentifiers]);
}
- (NSString *)description {
    return [NSString stringWithFormat:@"<%@: %p; identifier=%@; presented=%@>",
            NSStringFromClass([self class]), self, _identifier, self.presentedItemIdentifiers];
}
- (NSString *)debugDescription { return self.description; }
@end
