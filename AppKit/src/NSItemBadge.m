// SPDX-License-Identifier: MIT
#import <AppKit/NSItemBadge.h>

@implementation NSItemBadge
+ (instancetype)badgeWithCount:(long long)count { return [[self alloc] initWithCount:count < 0 ? 0 : (unsigned long long)count]; }
+ (instancetype)badgeWithText:(NSString *)text { return [[self alloc] initWithString:text]; }
+ (instancetype)indicatorBadge { return [[self alloc] initWithString:@""]; }
- (instancetype)init { return [self initWithCount:0]; }
- (instancetype)initWithString:(NSString *)string {
    self = [super init];
    if (self) { _text = [string copy] ?: @""; _count = 0; }
    return self;
}
- (instancetype)initWithCount:(unsigned long long)count {
    self = [super init];
    if (self) { _count = count; _text = count ? [[NSString alloc] initWithFormat:@"%llu", count] : @""; }
    return self;
}
- (NSString *)text { return _text ?: @""; }
- (void)setText:(NSString *)value { _text = [value copy] ?: @""; }
- (NSString *)stringValue { return self.text; }
- (void)setStringValue:(NSString *)value { _text = [value copy] ?: @""; }
- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)value { _backgroundColor = value; }
- (NSColor *)foregroundColor { return _foregroundColor; }
- (void)setForegroundColor:(NSColor *)value { _foregroundColor = value; }
- (NSColor *)badgeBackgroundColor { return _badgeBackgroundColor; }
- (void)setBadgeBackgroundColor:(NSColor *)value { _badgeBackgroundColor = value; }
- (NSColor *)badgeForegroundColor { return _badgeForegroundColor; }
- (void)setBadgeForegroundColor:(NSColor *)value { _badgeForegroundColor = value; }
- (id)copyWithZone:(NSZone *)zone {
    NSItemBadge *copy = [[[self class] allocWithZone:zone] initWithString:_text];
    copy->_count = _count;
    copy->_badgeBackgroundColor = _badgeBackgroundColor;
    copy->_badgeForegroundColor = _badgeForegroundColor;
    copy->_backgroundColor = _backgroundColor;
    copy->_foregroundColor = _foregroundColor;
    return copy;
}
- (BOOL)isEqual:(id)object {
    if (object == self) return YES;
    if (![object isKindOfClass:[NSItemBadge class]]) return NO;
    NSItemBadge *other = object;
    return _count == other->_count && [self.text isEqual:other.text] &&
        ((_badgeBackgroundColor == other->_badgeBackgroundColor) || [_badgeBackgroundColor isEqual:other->_badgeBackgroundColor]) &&
        ((_badgeForegroundColor == other->_badgeForegroundColor) || [_badgeForegroundColor isEqual:other->_badgeForegroundColor]) &&
        ((_backgroundColor == other->_backgroundColor) || [_backgroundColor isEqual:other->_backgroundColor]) &&
        ((_foregroundColor == other->_foregroundColor) || [_foregroundColor isEqual:other->_foregroundColor]);
}
- (NSUInteger)hash {
    return self.text.hash ^ (NSUInteger)_count ^ _badgeBackgroundColor.hash ^ _badgeForegroundColor.hash ^
        _backgroundColor.hash ^ _foregroundColor.hash;
}
@end
