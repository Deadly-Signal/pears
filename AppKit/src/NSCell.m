// SPDX-License-Identifier: MIT
#import <AppKit/NSCell.h>
#import <AppKit/NSControl.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSFormatter.h>

@implementation NSCell

- (instancetype)initTextCell:(NSString *)string
{
    self = [super init];
    if (self != nil) {
        _contents = [string isKindOfClass:[NSString class]] ? [string copy] : @"";
        _cFlags.disabled = 0;
        _cFlags.selectable = 1;
    }
    return self;
}

- (id)objectValue { return _contents; }
- (void)setObjectValue:(id)value
{
    // NSCell accepts arbitrary objects; keep the object identity/type intact.
    // stringValue is the textual projection used by text-oriented callers.
    // Do not use pointer identity as a no-op test: callers may mutate a
    // mutable value in place and then set it again to commit the new value.
    _contents = [value copy];
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (NSString *)stringValue
{
    if (_contents == nil) return @"";
    if ([_contents isKindOfClass:[NSString class]]) return _contents;
    if (_formatter != nil) {
        NSString *formatted = [_formatter stringForObjectValue:_contents];
        if ([formatted isKindOfClass:[NSString class]]) return formatted;
    }
    if ([_contents respondsToSelector:@selector(stringValue)]) {
        id value = [_contents stringValue];
        if ([value isKindOfClass:[NSString class]]) return value;
    }
    return [_contents description] ?: @"";
}
- (NSAttributedString *)attributedStringValue
{
    if (_cachedAttributedStringValue != nil) return _cachedAttributedStringValue;
    return [[NSAttributedString alloc] initWithString:self.stringValue ?: @""];
}
- (void)setAttributedStringValue:(NSAttributedString *)value
{
    if (value != nil && ![value isKindOfClass:[NSAttributedString class]]) return;
    _cachedAttributedStringValue = [value copy];
    _cachedAttributedStringGeneration = 0;
    _contents = [[value string] copy] ?: @"";
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
}
- (NSFormatter *)formatter { return _formatter; }
- (void)setFormatter:(NSFormatter *)formatter
{
    if (formatter != nil && ![formatter isKindOfClass:[NSFormatter class]]) return;
    _formatter = formatter;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (void)setStringValue:(NSString *)value
{
    _contents = [value isKindOfClass:[NSString class]] ? [value copy] : @"";
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (BOOL)hasValidObjectValue
{
    return !_cFlags.invalidObjectValue;
}
- (int)intValue
{
    if ([_contents respondsToSelector:@selector(intValue)]) {
        return (int)[_contents intValue];
    }
    return (int)[self.stringValue intValue];
}
- (void)setIntValue:(int)value
{
    _contents = @(value);
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (NSInteger)integerValue
{
    if ([_contents respondsToSelector:@selector(integerValue)]) {
        return (NSInteger)[_contents integerValue];
    }
    return (NSInteger)[self.stringValue integerValue];
}
- (void)setIntegerValue:(NSInteger)value
{
    _contents = @(value);
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (float)floatValue
{
    if ([_contents respondsToSelector:@selector(floatValue)]) {
        return (float)[_contents floatValue];
    }
    return [self.stringValue floatValue];
}
- (void)setFloatValue:(float)value
{
    [self setDoubleValue:(double)value];
}
- (double)doubleValue
{
    if ([_contents respondsToSelector:@selector(doubleValue)]) {
        return (double)[_contents doubleValue];
    }
    return [self.stringValue doubleValue];
}
- (void)setDoubleValue:(double)value
{
    _contents = @(value);
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    _cachedAttributedStringValue = nil;
    _cachedAttributedStringGeneration = 0;
}
- (NSString *)title { return [self stringValue]; }
- (void)setTitle:(NSString *)value { [self setStringValue:value]; }
- (BOOL)isEnabled { return !_cFlags.disabled; }
- (void)setEnabled:(BOOL)value { _cFlags.disabled = !value; }
- (BOOL)isEditable { return _cFlags.editable; }
- (void)setEditable:(BOOL)value { _cFlags.editable = value != NO; }
- (BOOL)isSelectable { return _cFlags.selectable; }
- (void)setSelectable:(BOOL)value { _cFlags.selectable = value != NO; }
- (long long)state
{
    if (_cFlags.inMixedState) return -1;
    return _cFlags.state ? 1 : 0;
}
- (void)setState:(long long)value
{
    // NSCell's public state domain is off/on/mixed; preserve the last bit
    // only for the two non-zero states, and don't implicitly opt into mixed.
    if (value < -1) value = -1;
    if (value > 1) value = 1;
    _cFlags.inMixedState = value == -1;
    _cFlags.state = value != 0;
}
- (BOOL)isHighlighted { return _cFlags.highlighted; }
- (void)setHighlighted:(BOOL)value { _cFlags.highlighted = value != NO; }
- (NSControl *)controlView { return _controlView; }
- (void)setControlView:(NSControl *)controlView
{
    _controlView = [controlView isKindOfClass:[NSControl class]] ? controlView : nil;
}
- (NSFont *)font { return _font; }
- (void)setFont:(NSFont *)font { _font = font; }
- (long long)alignment { return _cFlags.alignment; }
- (void)setAlignment:(long long)value { _cFlags.alignment = (unsigned int)value & 7; }
- (long long)userInterfaceLayoutDirection
{
    return _cFlags.layoutDirectionRTL ? 1 : 0;
}
- (void)setUserInterfaceLayoutDirection:(long long)direction
{
    // Tahoe only treats NSUserInterfaceLayoutDirectionRightToLeft (1) as RTL.
    _cFlags.layoutDirectionRTL = direction == 1;
}
- (BOOL)isBezeled { return _cFlags.bezeled; }
- (void)setBezeled:(BOOL)value { _cFlags.bezeled = value != NO; }
- (BOOL)isBordered { return _cFlags.bordered; }
- (void)setBordered:(BOOL)value { _cFlags.bordered = value != NO; }

- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)image
{
    if (image != nil && ![image isKindOfClass:[NSImage class]]) return;
    _image = image;
}

- (id)representedObject { return _representedObject; }
- (void)setRepresentedObject:(id)object { _representedObject = object; }

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [super init];
    if (self == nil) return nil;

    // Decode durable cell state; owning control and rendering caches are
    // intentionally restored by their containing view.
    id value = [coder decodeObjectForKey:@"NSContents"];
    _contents = [value copy] ?: @"";
    _cFlags.disabled = [coder decodeBoolForKey:@"NSDisabled"];
    _cFlags.editable = [coder decodeBoolForKey:@"NSEditable"];
    _cFlags.selectable = [coder decodeBoolForKey:@"NSSelectable"];
    _cFlags.state = [coder decodeBoolForKey:@"NSState"];
    _cFlags.inMixedState = [coder decodeBoolForKey:@"NSMixedState"];
    _cFlags.highlighted = [coder decodeBoolForKey:@"NSHighlighted"];
    _cFlags.bezeled = [coder decodeBoolForKey:@"NSBezeled"];
    _cFlags.bordered = [coder decodeBoolForKey:@"NSBordered"];
    _cFlags.alignment = (unsigned int)[coder decodeIntegerForKey:@"NSAlignment"] & 7;
    _cFlags.invalidObjectValue = 0;
    _cFlags.hasInvalidObject = 0;
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_contents forKey:@"NSContents"];
    [coder encodeBool:_cFlags.disabled forKey:@"NSDisabled"];
    [coder encodeBool:_cFlags.editable forKey:@"NSEditable"];
    [coder encodeBool:_cFlags.selectable forKey:@"NSSelectable"];
    [coder encodeBool:_cFlags.state forKey:@"NSState"];
    [coder encodeBool:_cFlags.inMixedState forKey:@"NSMixedState"];
    [coder encodeBool:_cFlags.highlighted forKey:@"NSHighlighted"];
    [coder encodeBool:_cFlags.bezeled forKey:@"NSBezeled"];
    [coder encodeBool:_cFlags.bordered forKey:@"NSBordered"];
    [coder encodeInteger:(NSInteger)_cFlags.alignment forKey:@"NSAlignment"];
}

// TODO: Implement tracking, layout, accessibility, focus, and drawing contracts.
@end
