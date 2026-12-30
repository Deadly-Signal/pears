// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFieldCell.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/runtime.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSView.h>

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
    if (_backgroundColor != value) {
        _backgroundColor = [value copy];
        [self.controlView setNeedsDisplay:YES];
    }
}
- (BOOL)drawsBackground { return _tfFlags.drawsBackground; }
- (void)setDrawsBackground:(BOOL)value
{
    BOOL draws = value != NO;
    if (_tfFlags.drawsBackground == draws) return;
    _tfFlags.drawsBackground = draws;
    [self.controlView setNeedsDisplay:YES];
}
- (NSColor *)textColor { return _textColor; }
- (void)setTextColor:(NSColor *)value
{
    if (_textColor != value) _textColor = [value copy];
    _tfFlags.invalidTextColor = 1;
    [self.controlView setNeedsDisplay:YES];
}
- (unsigned long long)bezelStyle { return _tfFlags.bezelStyle; }
- (void)setBezelStyle:(unsigned long long)value
{
    _tfFlags.bezelStyle = (unsigned int)value & 7;
    [self.controlView setNeedsDisplay:YES];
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
    CGFloat inset = self.isBezeled ? 3.0 : (self.isBordered ? 2.0 : 0.0);
    bounds.origin.x += inset;
    bounds.origin.y += inset;
    bounds.size.width = fmax(0.0, bounds.size.width - inset * 2.0);
    bounds.size.height = fmax(0.0, bounds.size.height - inset * 2.0);
    return bounds;
}

- (void)drawWithFrame:(struct CGRect)frame inView:(id)view
{
    if (_tfFlags.drawsBackground && _backgroundColor != nil) {
        [_backgroundColor set];
        NSRectFill(frame);
    }
    if (self.isBezeled || self.isBordered) {
        NSColor *edge = self.isEnabled ? [NSColor grayColor] : [NSColor disabledControlTextColor];
        [edge set];
        NSFrameRect(frame);
    }
    [super drawWithFrame:frame inView:view];
}

- (void)drawInteriorWithFrame:(struct CGRect)frame inView:(id)view
{
    if (self.stringValue.length == 0 && self.placeholderAttributedString != nil) {
        // TODO: Draw the attributed placeholder through the shared AppKit
        // text layout path; NSTextField currently renders placeholders itself.
        return;
    }
    [super drawInteriorWithFrame:frame inView:view];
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
    [self.controlView setNeedsDisplay:YES];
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
    [self.controlView setNeedsDisplay:YES];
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
