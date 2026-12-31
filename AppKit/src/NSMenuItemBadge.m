// SPDX-License-Identifier: MIT
#import <AppKit/NSMenuItemBadge.h>
#import <Foundation/NSNumber.h>

@implementation NSMenuItemBadge
+ (instancetype)alertsWithCount:(long long)count { return [[self alloc] initWithCount:count type:1]; }
+ (instancetype)newItemsWithCount:(long long)count { return [[self alloc] initWithCount:count type:2]; }
+ (instancetype)updatesWithCount:(long long)count { return [[self alloc] initWithCount:count type:3]; }
- (instancetype)initWithString:(NSString *)string
{
    self = [super init];
    if (self != nil) {
        _type = 0;
        _itemCount = 0;
        _customStringValue = [string copy] ?: @"";
        _stringValue = [_customStringValue copy];
    }
    return self;
}
- (instancetype)initWithCount:(long long)count { return [self initWithCount:count type:0]; }
- (instancetype)initWithCount:(long long)count type:(long long)type
{
    return [self initWithCount:count type:type usingPreferredLocalization:1];
}
- (instancetype)initWithCount:(long long)count type:(long long)type
    usingPreferredLocalization:(signed char)localization
{
    self = [super init];
    if (self != nil) {
        _itemCount = count < 0 ? 0 : count;
        _type = type;
        _usesPreferredLocalization = localization != 0;
        _stringValue = _itemCount == 0 ? @"" : [NSString stringWithFormat:@"%lld", _itemCount];
    }
    return self;
}
- (NSString *)stringValue { return _customStringValue ?: _stringValue ?: @""; }
- (void)setStringValue:(NSString *)value { _customStringValue = [value copy]; }
- (long long)itemCount { return _itemCount; }
- (long long)type { return _type; }
- (signed char)isEmpty { return self.stringValue.length == 0; }
- (id)copyWithZone:(NSZone *)zone
{
    NSMenuItemBadge *copy = [[[self class] allocWithZone:zone]
        initWithCount:_itemCount type:_type usingPreferredLocalization:_usesPreferredLocalization];
    copy->_customStringValue = [_customStringValue copy];
    copy->_stringValue = [_stringValue copy];
    return copy;
}
- (BOOL)isEqual:(id)object
{
    if (object == self)
        return YES;
    if (![object isKindOfClass:[NSMenuItemBadge class]])
        return NO;
    NSMenuItemBadge *other = object;
    return _itemCount == other->_itemCount && _type == other->_type &&
        [_customStringValue isEqual:other->_customStringValue] &&
        [self.stringValue isEqual:other.stringValue];
}
- (NSUInteger)hash { return self.stringValue.hash ^ (NSUInteger)_type ^ (NSUInteger)_itemCount; }
- (void)drawInRect:(NSRect)rect
{
    (void)rect;
    // TODO: Draw Tahoe menu badge capsule with the active appearance palette.
}
- (id)accessibilityLabel { return self.stringValue; }
@end
