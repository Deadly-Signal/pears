// SPDX-License-Identifier: MIT
#import <AppKit/NSTextField.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsTextFieldPropertiesKey;

static NSMutableDictionary *PearsTextFieldProperties(NSTextField *field, BOOL create)
{
    NSMutableDictionary *properties = objc_getAssociatedObject(field, &PearsTextFieldPropertiesKey);
    if (properties == nil && create) {
        properties = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(field, &PearsTextFieldPropertiesKey, properties,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return properties;
}

@implementation NSTextField

+ (instancetype)textFieldWithString:(NSString *)string
{
    NSTextField *field = [[self alloc] initWithFrame:NSMakeRect(0, 0, 0, 0)];
    field.stringValue = string;
    return field;
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _maximumNumberOfLines = 1;
        _shouldUpdateCachedLanguageAwareOutsets = 1;
        _shouldCheckCurrentContentsForBoundsOutsets = 1;
    }
    return self;
}

- (NSString *)stringValue
{
    return [super stringValue];
}

- (void)setStringValue:(NSString *)value
{
    [super setStringValue:value];
    [self setNeedsDisplay:YES];
}

- (id)objectValue
{
    return [super objectValue];
}

- (void)setObjectValue:(id)value
{
    [super setObjectValue:value];
    [self setNeedsDisplay:YES];
}

#define FIELD_BOOL_PROPERTY(Name, key, defaultValue) \
- (BOOL)is##Name { return PearsTextFieldProperties(self, NO)[@key] ? \
    [PearsTextFieldProperties(self, NO)[@key] boolValue] : (defaultValue); } \
- (void)set##Name:(BOOL)value { PearsTextFieldProperties(self, YES)[@key] = @(value); \
    [self setNeedsDisplay:YES]; }

FIELD_BOOL_PROPERTY(Editable, "editable", NO)
FIELD_BOOL_PROPERTY(Selectable, "selectable", YES)
FIELD_BOOL_PROPERTY(Bezeled, "bezeled", YES)
FIELD_BOOL_PROPERTY(Bordered, "bordered", YES)

- (BOOL)drawsBackground
{
    id value = PearsTextFieldProperties(self, NO)[@"drawsBackground"];
    return value == nil ? YES : [value boolValue];
}

- (void)setDrawsBackground:(BOOL)value
{
    PearsTextFieldProperties(self, YES)[@"drawsBackground"] = @(value);
    [self setNeedsDisplay:YES];
}

- (NSString *)placeholderString { return PearsTextFieldProperties(self, NO)[@"placeholderString"]; }
- (void)setPlaceholderString:(NSString *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) [properties removeObjectForKey:@"placeholderString"];
    else properties[@"placeholderString"] = [value copy];
    [self setNeedsDisplay:YES];
}
- (NSColor *)backgroundColor { return PearsTextFieldProperties(self, NO)[@"backgroundColor"]; }
- (void)setBackgroundColor:(NSColor *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) [properties removeObjectForKey:@"backgroundColor"];
    else properties[@"backgroundColor"] = [value copy];
    [self setNeedsDisplay:YES];
}
- (NSColor *)textColor { return PearsTextFieldProperties(self, NO)[@"textColor"]; }
- (void)setTextColor:(NSColor *)value
{
    NSMutableDictionary *properties = PearsTextFieldProperties(self, YES);
    if (value == nil) [properties removeObjectForKey:@"textColor"];
    else properties[@"textColor"] = [value copy];
    [self setNeedsDisplay:YES];
}
- (long long)textAlignment { return [PearsTextFieldProperties(self, NO)[@"textAlignment"] longLongValue]; }
- (void)setTextAlignment:(long long)value { PearsTextFieldProperties(self, YES)[@"textAlignment"] = @(value); [self setNeedsDisplay:YES]; }
- (unsigned long long)lineBreakStrategy { return [PearsTextFieldProperties(self, NO)[@"lineBreakStrategy"] unsignedLongLongValue]; }
- (void)setLineBreakStrategy:(unsigned long long)value { PearsTextFieldProperties(self, YES)[@"lineBreakStrategy"] = @(value); [self setNeedsDisplay:YES]; }

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;

    NSRect bounds = self.bounds;
    if (self.drawsBackground) {
        NSColor *background = self.backgroundColor ?: [NSColor textBackgroundColor];
        [background setFill];
        NSRectFill(bounds);
    }
    if (self.isBordered || self.isBezeled) {
        [[NSColor grayColor] setStroke];
        NSFrameRect(bounds);
    }

    NSString *text = self.stringValue;
    BOOL placeholder = text.length == 0;
    if (placeholder)
        text = self.placeholderString;
    if (text.length == 0)
        return;

    // TODO: Add multiline layout and honor lineBreakStrategy in text fitting.
    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    if (font == NULL)
        return;
    NSDictionary *attributes = @{
        (__bridge id)kCTFontAttributeName: (__bridge id)font
    };
    NSAttributedString *attributed = [[NSAttributedString alloc]
        initWithString:text attributes:attributes];
    CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attributed);
    if (line == NULL) {
        CFRelease(font);
        return;
    }

    double ascent = 0.0;
    double descent = 0.0;
    double leading = 0.0;
    double width = CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
    double inset = (self.isBordered || self.isBezeled) ? 5.0 : 2.0;
    double left = bounds.origin.x + inset;
    double right = NSMaxX(bounds) - inset;
    double availableWidth = fmax(0.0, right - left);
    long long alignment = self.textAlignment;
    double x = left;
    if (width <= availableWidth && alignment == 1)
        x = right - width;
    else if (width <= availableWidth && alignment == 2)
        x = left + (availableWidth - width) / 2.0;

    CGContextSaveGState(context);
    CGContextClipToRect(context, CGRectMake(left, bounds.origin.y,
                                            availableWidth, bounds.size.height));
    NSColor *color = self.textColor ?: (placeholder ? [NSColor grayColor] : [NSColor textColor]);
    [color setFill];
    double baseline = bounds.origin.y +
        (bounds.size.height - (ascent + descent + leading)) / 2.0 + descent;
    CGContextSetTextPosition(context, x, baseline);
    CTLineDraw(line, context);
    CGContextRestoreGState(context);
    CFRelease(line);
    CFRelease(font);
}

@end
