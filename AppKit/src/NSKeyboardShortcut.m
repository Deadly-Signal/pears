// SPDX-License-Identifier: MIT
#import <AppKit/NSKeyboardShortcut.h>
#import <AppKit/NSMenuItem.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

@implementation NSKeyboardShortcut
+ (instancetype)shortcutWithKeyEquivalent:(NSString *)equivalent modifierMask:(unsigned long long)mask
{
    return [[self alloc] initWithKeyEquivalent:equivalent modifierMask:mask];
}
+ (instancetype)emptyShortcut { return [[self alloc] initWithKeyEquivalent:@"" modifierMask:0]; }
+ (instancetype)preferredShortcutForItem:(NSMenuItem *)item
{
    return item == nil ? nil : [self shortcutWithKeyEquivalent:item.keyEquivalent
        modifierMask:item.keyEquivalentModifierMask];
}
- (instancetype)initWithKeyEquivalent:(NSString *)equivalent modifierMask:(unsigned long long)mask
{
    self = [super init];
    if (self != nil) {
        _keyEquivalent = [equivalent copy] ?: @"";
        _modifierMask = mask;
    }
    return self;
}
- (NSString *)keyEquivalent { return _keyEquivalent; }
- (unsigned long long)modifierMask { return _modifierMask; }
- (NSString *)localizedKeyEquivalentDisplayName
{
    return _keyEquivalent.length == 0 ? @"" : _keyEquivalent.uppercaseString;
}
- (NSString *)localizedModifierMaskDisplayName
{
    NSMutableString *result = [NSMutableString string];
    if ((_modifierMask & NSEventModifierFlagControl) != 0) [result appendString:@"⌃"];
    if ((_modifierMask & NSEventModifierFlagOption) != 0) [result appendString:@"⌥"];
    if ((_modifierMask & NSEventModifierFlagShift) != 0) [result appendString:@"⇧"];
    if ((_modifierMask & NSEventModifierFlagCommand) != 0) [result appendString:@"⌘"];
    return result;
}
- (NSString *)localizedDisplayName
{
    return [self.localizedModifierMaskDisplayName stringByAppendingString:
        self.localizedKeyEquivalentDisplayName];
}
- (NSString *)localizedDescription { return self.localizedDisplayName; }
- (NSString *)displayName { return self.localizedDisplayName; }
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_keyEquivalent forKey:@"keyEquivalent"];
    [coder encodeObject:@(_modifierMask) forKey:@"modifierMask"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSString *equivalent = [coder decodeObjectForKey:@"keyEquivalent"];
    NSNumber *encodedMask = [coder decodeObjectForKey:@"modifierMask"];
    unsigned long long mask = encodedMask.unsignedLongLongValue;
    return [self initWithKeyEquivalent:equivalent modifierMask:mask];
}
- (id)copyWithZone:(NSZone *)zone
{
    return [[[self class] allocWithZone:zone] initWithKeyEquivalent:_keyEquivalent
        modifierMask:_modifierMask];
}
- (BOOL)isEqual:(id)object
{
    return object == self || ([object isKindOfClass:[NSKeyboardShortcut class]] &&
        _modifierMask == [(NSKeyboardShortcut *)object modifierMask] &&
        [_keyEquivalent isEqual:[(NSKeyboardShortcut *)object keyEquivalent]]);
}
- (NSUInteger)hash { return _keyEquivalent.hash ^ (NSUInteger)_modifierMask; }
- (NSString *)description { return self.localizedDisplayName; }
@end
