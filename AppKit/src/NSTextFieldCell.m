// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFieldCell.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/runtime.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <math.h>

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
    CGFloat horizontal = 0.0, vertical = 0.0;
    if (self.isBezeled || self.isBordered) {
        switch (self.bezelStyle) {
            case 2: case 3: case 4: case 6: case 10:
                horizontal = 4.0; vertical = 2.0; break;
            case 11:
                horizontal = 3.0; vertical = 2.0; break;
            case 15:
                horizontal = 2.0; vertical = 1.0; break;
            default:
                horizontal = 5.0; vertical = 3.0; break;
        }
    }
    bounds.origin.x += horizontal;
    bounds.origin.y += vertical;
    bounds.size.width = fmax(0.0, bounds.size.width - horizontal * 2.0);
    bounds.size.height = fmax(0.0, bounds.size.height - vertical * 2.0);
    return bounds;
}

- (struct CGRect)titleRectForBounds:(struct CGRect)bounds
{
    return [self drawingRectForBounds:bounds];
}

- (struct CGRect)_editingBoundsForBounds:(struct CGRect)bounds
{
    return [self drawingRectForBounds:bounds];
}

- (void)drawWithFrame:(struct CGRect)frame inView:(id)view
{
    if (_tfFlags.drawsBackground) {
        NSColor *background = _backgroundColor ?: [NSColor textBackgroundColor];
        [background setFill];
        NSRectFill(frame);
    }
    if (self.isBezeled || self.isBordered) {
        // TODO: Replace the neutral outline with Tahoe visual-provider bezel
        // metrics, state-specific materials, and focus-ring rendering.
        NSColor *edge = self.isEnabled ? [NSColor grayColor] :
            [NSColor disabledControlTextColor];
        [edge setStroke];
        CGFloat inset = self.isBezeled ? 0.5 : 0.0;
        NSFrameRect(NSInsetRect(frame, inset, inset));
    }
    [super drawWithFrame:frame inView:view];
}

- (void)drawInteriorWithFrame:(struct CGRect)frame inView:(id)view
{
    if (self.stringValue.length == 0) {
        NSAttributedString *placeholder = self.placeholderAttributedString;
        NSString *plain = placeholder == nil ? self.placeholderString : placeholder.string;
        if (plain.length != 0) {
            NSAttributedString *drawing = placeholder;
            if (drawing == nil) {
                CTFontRef font = CTFontCreateUIFontForLanguage(
                    kCTFontUIFontSystem, 13.0, NULL);
                if (font == NULL) {
                    [super drawInteriorWithFrame:[self drawingRectForBounds:frame]
                                          inView:view];
                    return;
                }
                NSDictionary *attributes = @{
                    (__bridge NSString *)kCTFontAttributeName:
                        (__bridge id)font
                };
                drawing = [[NSAttributedString alloc] initWithString:plain
                    attributes:attributes];
                CFRelease(font);
            }
            CGContextRef context = [NSGraphicsContext currentContext].CGContext;
            if (context != NULL) {
                CTLineRef line = CTLineCreateWithAttributedString(
                    (__bridge CFAttributedStringRef)drawing);
                if (line != NULL) {
                    NSRect textFrame = [self drawingRectForBounds:frame];
                    CGContextSaveGState(context);
                    CGContextClipToRect(context, textFrame);
                    CGFloat ascent = 0.0, descent = 0.0, leading = 0.0;
                    double width = CTLineGetTypographicBounds(line, &ascent,
                                                               &descent, &leading);
                    NSColor *placeholderColor = [NSColor grayColor];
                    [placeholderColor setFill];
                    CGFloat x = textFrame.origin.x;
                    if (width < textFrame.size.width && self.alignment == 1)
                        x = NSMaxX(textFrame) - width;
                    else if (width < textFrame.size.width && self.alignment == 2)
                        x += (textFrame.size.width - width) / 2.0;
                    CGFloat y = textFrame.origin.y +
                        (textFrame.size.height - ascent - descent - leading) / 2.0 + descent;
                    CGContextSetTextPosition(context, x, y);
                    CTLineDraw(line, context);
                    CGContextRestoreGState(context);
                    CFRelease(line);
                }
            }
            return;
        }
    }
    [super drawInteriorWithFrame:[self drawingRectForBounds:frame] inView:view];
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
