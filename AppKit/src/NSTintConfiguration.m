// SPDX-License-Identifier: MIT
#import <AppKit/NSTintConfiguration.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSString.h>
@implementation NSTintConfiguration
+ (BOOL)supportsSecureCoding { return YES; }
+ (instancetype)defaultTintConfiguration { NSTintConfiguration *v = [[self alloc] init]; v->_type = 0; v->_allowsAccentOverride = 1; return v; }
+ (instancetype)monochromeTintConfiguration { NSTintConfiguration *v = [[self alloc] init]; v->_type = 1; v->_allowsAccentOverride = 0; return v; }
+ (instancetype)tintConfigurationWithFixedColor:(NSColor *)color { NSTintConfiguration *v = [[self alloc] init]; v->_type = 2; v->_tintColor = color; v->_allowsAccentOverride = 0; return v; }
+ (instancetype)tintConfigurationWithPreferredColor:(NSColor *)color { NSTintConfiguration *v = [[self alloc] init]; v->_type = 3; v->_tintColor = color; v->_allowsAccentOverride = 1; return v; }
- (long long)_type { return _type; }
- (void)_setType:(long long)value { _type = value; }
- (NSColor *)_tintColor { return _tintColor; }
- (void)_setTintColor:(NSColor *)value { _tintColor = value; }
- (signed char)_allowsAccentOverride { return _allowsAccentOverride; }
- (void)_setAllowsAccentOverride:(signed char)value { _allowsAccentOverride = value; }
- (NSColor *)baseTintColor { return _tintColor ?: [NSColor blueColor]; }
- (NSColor *)equivalentContentTintColor { return self.baseTintColor; }
- (signed char)adaptsToUserAccentColor { return _allowsAccentOverride && (_type == 0 || _type == 3); }
- (NSColor *)_sidebarRowTintColorForSelectedRow:(signed char)selected wantsSolarium:(signed char)solarium contentType:(long long)type {
    (void)type; if (!selected) return [NSColor clearColor]; NSColor *color = self.baseTintColor;
    return solarium ? [color blendedColorWithFraction:0.15 ofColor:[NSColor whiteColor]] : color;
}
- (id)copyWithZone:(NSZone *)zone { (void)zone; NSTintConfiguration *v = [[[self class] alloc] init]; v->_type = _type; v->_allowsAccentOverride = _allowsAccentOverride; v->_tintColor = _tintColor; return v; }
- (id)initWithCoder:(NSCoder *)coder { if ((self = [super init])) { _type = [coder decodeInt64ForKey:@"type"]; _allowsAccentOverride = [coder decodeBoolForKey:@"allowsAccentOverride"]; _tintColor = [coder decodeObjectOfClass:[NSColor class] forKey:@"tintColor"]; } return self; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeInt64:_type forKey:@"type"]; [coder encodeBool:_allowsAccentOverride forKey:@"allowsAccentOverride"]; [coder encodeObject:_tintColor forKey:@"tintColor"]; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: type=%lld color=%@>", [self class], _type, _tintColor]; }
@end
