// SPDX-License-Identifier: MIT
#import <AppKit/NSCell.h>

@implementation NSCell

- (instancetype)initTextCell:(NSString *)string
{
    self = [super init];
    if (self != nil) {
        _contents = [string copy];
        _cFlags.disabled = 0;
        _cFlags.selectable = 1;
    }
    return self;
}

- (id)objectValue { return _contents; }
- (void)setObjectValue:(id)value { _contents = [value copy]; }
- (NSString *)stringValue
{
    if (_contents == nil) return @"";
    if ([_contents isKindOfClass:[NSString class]]) return _contents;
    return [_contents description] ?: @"";
}
- (void)setStringValue:(NSString *)value { _contents = [value copy] ?: @""; }
- (NSString *)title { return [self stringValue]; }
- (void)setTitle:(NSString *)value { [self setStringValue:value]; }
- (BOOL)isEnabled { return !_cFlags.disabled; }
- (void)setEnabled:(BOOL)value { _cFlags.disabled = !value; }
- (BOOL)isEditable { return _cFlags.editable; }
- (void)setEditable:(BOOL)value { _cFlags.editable = value != NO; }
- (BOOL)isSelectable { return _cFlags.selectable; }
- (void)setSelectable:(BOOL)value { _cFlags.selectable = value != NO; }
- (NSFont *)font { return _font; }
- (void)setFont:(NSFont *)font { _font = font; }
- (long long)alignment { return _cFlags.alignment; }
- (void)setAlignment:(long long)value { _cFlags.alignment = (unsigned int)value & 7; }
- (BOOL)isBezeled { return _cFlags.bezeled; }
- (void)setBezeled:(BOOL)value { _cFlags.bezeled = value != NO; }
- (BOOL)isBordered { return _cFlags.bordered; }
- (void)setBordered:(BOOL)value { _cFlags.bordered = value != NO; }

// TODO: Implement the full NSCell value conversion, coding, tracking, layout,
// accessibility, focus, and drawing contracts.
@end
