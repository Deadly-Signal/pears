// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFieldCell.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/runtime.h>

static char PearsTextFieldCellStateKey;
static NSString * const PearsPlaceholderStringKey = @"placeholderString";
static NSString * const PearsPlaceholderAttributedStringKey = @"placeholderAttributedString";
static NSString * const PearsAllowedInputSourceLocalesKey = @"allowedInputSourceLocales";

static NSMutableDictionary *PearsTextFieldCellState(NSTextFieldCell *cell, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(cell, &PearsTextFieldCellStateKey);
    if (state == nil && create) {
        state = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(cell, &PearsTextFieldCellStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSTextFieldCell
- (instancetype)initTextCell:(NSString *)string
{
    self = [super initTextCell:string];
    if (self != nil) {
        _tfFlags.drawsBackground = 1;
        _tfFlags.bezelStyle = 1;
    }
    return self;
}
- (NSColor *)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(NSColor *)value
{
    if (_backgroundColor != value) _backgroundColor = [value copy];
}
- (BOOL)drawsBackground { return _tfFlags.drawsBackground; }
- (void)setDrawsBackground:(BOOL)value { _tfFlags.drawsBackground = value != NO; }
- (NSColor *)textColor { return _textColor; }
- (void)setTextColor:(NSColor *)value
{
    if (_textColor != value) _textColor = [value copy];
    _tfFlags.invalidTextColor = 1;
}
- (unsigned long long)bezelStyle { return _tfFlags.bezelStyle; }
- (void)setBezelStyle:(unsigned long long)value
{
    _tfFlags.bezelStyle = (unsigned int)value & 7;
}

- (void)setEditable:(BOOL)value
{
    [super setEditable:value];
    _tfFlags.invalidTextColor = 1;
}

- (void)setSelectable:(BOOL)value
{
    [super setSelectable:value];
    _tfFlags.invalidTextColor = 1;
}

- (struct CGRect)drawingRectForBounds:(struct CGRect)bounds
{
    // Baseline behavior: subclasses such as NSTableHeaderCell adjust this
    // rect for sort indicators and other decorations.
    return bounds;
}

- (NSString *)placeholderString
{
    NSDictionary *state = PearsTextFieldCellState(self, NO);
    NSString *string = state[PearsPlaceholderStringKey];
    if (string != nil)
        return string;
    return [state[PearsPlaceholderAttributedStringKey] string];
}

- (void)setPlaceholderString:(NSString *)string
{
    NSMutableDictionary *state = PearsTextFieldCellState(self, YES);
    [state removeObjectForKey:PearsPlaceholderAttributedStringKey];
    if (string == nil)
        [state removeObjectForKey:PearsPlaceholderStringKey];
    else
        state[PearsPlaceholderStringKey] = [string copy];
}

- (NSAttributedString *)placeholderAttributedString
{
    return PearsTextFieldCellState(self, NO)[PearsPlaceholderAttributedStringKey];
}

- (void)setPlaceholderAttributedString:(NSAttributedString *)string
{
    NSMutableDictionary *state = PearsTextFieldCellState(self, YES);
    if (string == nil) {
        [state removeObjectForKey:PearsPlaceholderAttributedStringKey];
        [state removeObjectForKey:PearsPlaceholderStringKey];
        return;
    }
    NSAttributedString *copy = [string copy];
    state[PearsPlaceholderAttributedStringKey] = copy;
    state[PearsPlaceholderStringKey] = [copy.string copy];
}

- (NSArray *)allowedInputSourceLocales
{
    return PearsTextFieldCellState(self, NO)[PearsAllowedInputSourceLocalesKey];
}

- (void)setAllowedInputSourceLocales:(NSArray *)locales
{
    NSMutableDictionary *state = PearsTextFieldCellState(self, YES);
    if (locales == nil)
        [state removeObjectForKey:PearsAllowedInputSourceLocalesKey];
    else
        state[PearsAllowedInputSourceLocalesKey] = [locales copy];
}

- (BOOL)_wantsContentAwareTypesettingLanguage
{
    return _tfFlags.wantsContentAwareTypesettingLanguage;
}

- (void)_setWantsContentAwareTypesettingLanguage:(BOOL)language
{
    _tfFlags.wantsContentAwareTypesettingLanguage = language != NO;
}
@end
