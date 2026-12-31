// SPDX-License-Identifier: MIT
#import <AppKit/NSTextFieldCell.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/runtime.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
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

typedef struct {
    CGFloat horizontalInset;
    CGFloat verticalInset;
    CGFloat borderWidth;
    CGFloat focusOutset;
    BOOL rounded;
} PearsTextFieldBezelMetrics;

// TODO: Match the private Tahoe visual-provider material recipe when its
// runtime interface can be inspected safely; these measured metrics remain
// the portable fallback.
static PearsTextFieldBezelMetrics PearsTextFieldMetrics(unsigned long long style,
                                                         BOOL bezeled)
{
    PearsTextFieldBezelMetrics metrics = { 5.0, 3.0, 1.0, 2.0, YES };
    switch (style) {
        case 2: case 3: case 4: case 6: case 10:
            metrics.horizontalInset = 4.0;
            metrics.verticalInset = 2.0;
            metrics.rounded = NO;
            break;
        case 11:
            metrics.horizontalInset = 3.0;
            metrics.verticalInset = 2.0;
            metrics.rounded = NO;
            break;
        case 15:
            metrics.horizontalInset = 2.0;
            metrics.verticalInset = 1.0;
            metrics.rounded = YES;
            break;
        default:
            break;
    }
    if (!bezeled) {
        metrics.borderWidth = 1.0;
        metrics.focusOutset = 1.0;
    }
    return metrics;
}

static void PearsTextFieldAddBezelPath(CGContextRef context, NSRect rect,
                                       BOOL rounded)
{
    if (!rounded) {
        CGContextAddRect(context, rect);
        return;
    }
    CGFloat radius = fmin(5.0, fmin(rect.size.width, rect.size.height) * 0.25);
    CGContextMoveToPoint(context, rect.origin.x + radius, rect.origin.y);
    CGContextAddLineToPoint(context, NSMaxX(rect) - radius, rect.origin.y);
    CGContextAddLineToPoint(context, NSMaxX(rect), rect.origin.y + radius);
    CGContextAddLineToPoint(context, NSMaxX(rect), NSMaxY(rect) - radius);
    CGContextAddLineToPoint(context, NSMaxX(rect) - radius, NSMaxY(rect));
    CGContextAddLineToPoint(context, rect.origin.x + radius, NSMaxY(rect));
    CGContextAddLineToPoint(context, rect.origin.x, NSMaxY(rect) - radius);
    CGContextAddLineToPoint(context, rect.origin.x, rect.origin.y + radius);
    CGContextClosePath(context);
}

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
        PearsTextFieldBezelMetrics metrics =
            PearsTextFieldMetrics(self.bezelStyle, self.isBezeled);
        horizontal = metrics.horizontalInset;
        vertical = metrics.verticalInset;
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
        PearsTextFieldBezelMetrics metrics =
            PearsTextFieldMetrics(self.bezelStyle, self.isBezeled);
        BOOL focused = [view respondsToSelector:@selector(window)] &&
            ((NSView *)view).window.firstResponder == view;
        NSColor *fill = self.isEnabled ? [NSColor textBackgroundColor] :
            [NSColor colorWithCalibratedWhite:0.94 alpha:1.0];
        [fill setFill];
        NSRectFill(frame);
        CGContextRef context = [NSGraphicsContext currentContext].CGContext;
        if (context != NULL) {
            NSRect bezel = NSInsetRect(frame, metrics.borderWidth * 0.5,
                                       metrics.borderWidth * 0.5);
            // Layer a light upper edge and darker lower edge to approximate
            // the recessed Tahoe text-entry bezel rather than a flat outline.
            PearsTextFieldAddBezelPath(context, bezel, metrics.rounded);
            CGContextSetRGBStrokeColor(context,
                self.isEnabled ? 0.72 : 0.79,
                self.isEnabled ? 0.72 : 0.79,
                self.isEnabled ? 0.74 : 0.81, 1.0);
            CGContextSetLineWidth(context, metrics.borderWidth);
            CGContextStrokePath(context);
            NSRect inner = NSInsetRect(bezel, metrics.borderWidth, metrics.borderWidth);
            PearsTextFieldAddBezelPath(context, inner, metrics.rounded);
            CGContextSetRGBStrokeColor(context,
                self.isEnabled ? 0.49 : 0.68,
                self.isEnabled ? 0.49 : 0.68,
                self.isEnabled ? 0.51 : 0.70, 0.72);
            CGContextSetLineWidth(context, 0.65);
            CGContextStrokePath(context);
            if (focused && self.isEnabled) {
                NSRect focus = NSInsetRect(frame, -metrics.focusOutset,
                                            -metrics.focusOutset);
                PearsTextFieldAddBezelPath(context, focus, metrics.rounded);
                CGContextSetRGBStrokeColor(context, 0.16, 0.48, 0.94, 0.72);
                CGContextSetLineWidth(context, 2.0);
                CGContextStrokePath(context);
            }
        }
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
