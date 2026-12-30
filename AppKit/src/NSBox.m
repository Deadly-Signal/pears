// SPDX-License-Identifier: MIT
#import <AppKit/NSBox.h>
#import <AppKit/NSCell.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSString.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>

// Association storage preserves NSView's existing instance layout.
static char PearsBoxTypeKey;
static char PearsBoxBorderTypeKey;
static char PearsBoxTitlePositionKey;
static char PearsBoxTitleKey;
static char PearsBoxBorderWidthKey;
static char PearsBoxCornerRadiusKey;
static char PearsBoxTransparentKey;
static char PearsBoxBorderColorKey;
static char PearsBoxFillColorKey;
static char PearsBoxTitleFontKey;
static char PearsBoxTitleCellKey;

enum { PearsBoxNoBorder = 0, PearsBoxLineBorder = 1, PearsBoxBezelBorder = 2,
       PearsBoxGrooveBorder = 3 };
enum { PearsBoxNoTitle = 0, PearsBoxAboveTop = 1, PearsBoxAtTop = 2,
       PearsBoxBelowTop = 3, PearsBoxAboveBottom = 4, PearsBoxAtBottom = 5,
       PearsBoxBelowBottom = 6 };

static NSInteger PearsBoxInteger(id box, const void *key)
{
    return [objc_getAssociatedObject(box, key) integerValue];
}

static void PearsBoxSetInteger(id box, const void *key, NSInteger value)
{
    objc_setAssociatedObject(box, key, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static double PearsBoxDouble(id box, const void *key)
{
    return [objc_getAssociatedObject(box, key) doubleValue];
}

static void PearsBoxSetDouble(id box, const void *key, double value)
{
    objc_setAssociatedObject(box, key, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static CTFontRef PearsBoxCreateTitleFont(NSBox *box)
{
    id font = [box titleFont];
    double size = [font respondsToSelector:@selector(pointSize)] ?
        ((double (*)(id, SEL))objc_msgSend)(font, @selector(pointSize)) : 13.0;
    if (!isfinite(size) || size <= 0.0)
        size = 13.0;
    if ([font respondsToSelector:@selector(fontName)]) {
        NSString *fontName = ((id (*)(id, SEL))objc_msgSend)(font,
                                                             @selector(fontName));
        if ([fontName isKindOfClass:[NSString class]] && fontName.length > 0) {
            CTFontRef namedFont = CTFontCreateWithName(
                (__bridge CFStringRef)fontName, size, NULL);
            if (namedFont != NULL)
                return namedFont;
        }
    }
    return CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, size, NULL);
}

static CTLineRef PearsBoxCreateTitleLine(NSString *title, CTFontRef font)
{
    if (title.length == 0 || font == NULL)
        return NULL;
    NSDictionary *attributes = @{
        (__bridge id)kCTFontAttributeName: (__bridge id)font
    };
    NSAttributedString *attributed = [[NSAttributedString alloc]
        initWithString:title attributes:attributes];
    return CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attributed);
}

@implementation NSBox

- (instancetype)initWithFrame:(NSRect)frame { return [super initWithFrame:frame]; }
- (NSBoxType)boxType { return (NSBoxType)PearsBoxInteger(self, &PearsBoxTypeKey); }
- (void)setBoxType:(NSBoxType)value { PearsBoxSetInteger(self, &PearsBoxTypeKey, value); [self setNeedsDisplay:YES]; }
- (NSBorderType)borderType { return (NSBorderType)PearsBoxInteger(self, &PearsBoxBorderTypeKey); }
- (void)setBorderType:(NSBorderType)value { PearsBoxSetInteger(self, &PearsBoxBorderTypeKey, value); [self setNeedsDisplay:YES]; }
- (NSTitlePosition)titlePosition { return (NSTitlePosition)PearsBoxInteger(self, &PearsBoxTitlePositionKey); }
- (void)setTitlePosition:(NSTitlePosition)value { PearsBoxSetInteger(self, &PearsBoxTitlePositionKey, value); [self setNeedsDisplay:YES]; }
- (NSString *)title { return objc_getAssociatedObject(self, &PearsBoxTitleKey); }
- (NSCell *)titleCell
{
    NSCell *cell = objc_getAssociatedObject(self, &PearsBoxTitleCellKey);
    if (cell == nil) {
        cell = [[NSCell alloc] initTextCell:[self title] ?: @""];
        cell.font = objc_getAssociatedObject(self, &PearsBoxTitleFontKey);
        objc_setAssociatedObject(self, &PearsBoxTitleCellKey, cell,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return cell;
}
- (void)setTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsBoxTitleKey, [title copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSCell *cell = objc_getAssociatedObject(self, &PearsBoxTitleCellKey);
    if (cell != nil)
        cell.title = title ?: @"";
    [self setNeedsDisplay:YES];
}
- (id)titleFont
{
    NSCell *cell = objc_getAssociatedObject(self, &PearsBoxTitleCellKey);
    return cell != nil ? cell.font :
        objc_getAssociatedObject(self, &PearsBoxTitleFontKey);
}
- (void)setTitleFont:(id)font
{
    objc_setAssociatedObject(self, &PearsBoxTitleFontKey, font,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSCell *cell = objc_getAssociatedObject(self, &PearsBoxTitleCellKey);
    if (cell != nil)
        cell.font = font;
    [self setNeedsDisplay:YES];
}
- (double)borderWidth { return PearsBoxDouble(self, &PearsBoxBorderWidthKey); }
- (void)setBorderWidth:(double)value
{
    if (!isfinite(value) || value < 0.0) value = 0.0;
    PearsBoxSetDouble(self, &PearsBoxBorderWidthKey, value);
    [self setNeedsDisplay:YES];
}
- (double)cornerRadius { return PearsBoxDouble(self, &PearsBoxCornerRadiusKey); }
- (void)setCornerRadius:(double)value
{
    if (!isfinite(value) || value < 0.0) value = 0.0;
    PearsBoxSetDouble(self, &PearsBoxCornerRadiusKey, value);
    [self setNeedsDisplay:YES];
}
- (BOOL)isTransparent { return [objc_getAssociatedObject(self, &PearsBoxTransparentKey) boolValue]; }
- (void)setTransparent:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsBoxTransparentKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSRect)borderRect
{
    NSRect bounds = self.bounds;
    double inset = [self borderType] == PearsBoxNoBorder ? 0.0 : [self borderWidth];
    inset = MIN(inset, MIN(bounds.size.width, bounds.size.height) * 0.5);
    return NSMakeRect(bounds.origin.x + inset, bounds.origin.y + inset,
                      MAX(0.0, bounds.size.width - inset * 2.0),
                      MAX(0.0, bounds.size.height - inset * 2.0));
}

- (NSRect)titleRect
{
    NSString *title = [self title];
    NSRect bounds = self.bounds;
    if (title.length == 0 || [self titlePosition] == PearsBoxNoTitle ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0) return NSZeroRect;
    CTFontRef font = PearsBoxCreateTitleFont(self);
    if (font == NULL)
        return NSZeroRect;
    CTLineRef line = PearsBoxCreateTitleLine(title, font);
    double ascent = 0.0, descent = 0.0, leading = 0.0;
    double measuredWidth = line == NULL ? 0.0 :
        CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
    if (line != NULL) CFRelease(line);
    CFRelease(font);
    double titleWidth = MIN(bounds.size.width, MAX(8.0, measuredWidth + 8.0));
    double titleHeight = MIN(bounds.size.height, MAX(1.0, ascent + descent + leading));
    double top = bounds.origin.y + bounds.size.height;
    double y = top - titleHeight;
    NSTitlePosition position = [self titlePosition];
    if (position == PearsBoxAtTop) y = top - titleHeight * 0.75;
    else if (position == PearsBoxBelowTop) y = top - titleHeight * 2.0;
    else if (position == PearsBoxAboveBottom) y = bounds.origin.y;
    else if (position == PearsBoxAtBottom) y = bounds.origin.y - titleHeight * 0.25;
    else if (position == PearsBoxBelowBottom) y = bounds.origin.y - titleHeight;
    y = MAX(bounds.origin.y, MIN(y, top - titleHeight));
    double left = bounds.origin.x + 8.0;
    double right = bounds.origin.x + bounds.size.width - 8.0 - titleWidth;
    double x = left;
    switch ([self titleCell].alignment) {
    case 1: // NSRightTextAlignment
        x = right;
        break;
    case 2: // NSCenterTextAlignment
        x = bounds.origin.x + (bounds.size.width - titleWidth) * 0.5;
        break;
    default:
        break;
    }
    x = MAX(bounds.origin.x, MIN(x,
        bounds.origin.x + MAX(0.0, bounds.size.width - titleWidth)));
    titleWidth = MIN(titleWidth,
        MAX(0.0, bounds.origin.x + bounds.size.width - x));
    return NSMakeRect(x, y, titleWidth, titleHeight);
}

- (NSColor *)borderColor
{
    NSColor *color = objc_getAssociatedObject(self, &PearsBoxBorderColorKey);
    return color ?: [NSColor grayColor];
}

- (void)setBorderColor:(NSColor *)color
{
    objc_setAssociatedObject(self, &PearsBoxBorderColorKey, [color copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSColor *)fillColor
{
    NSColor *color = objc_getAssociatedObject(self, &PearsBoxFillColorKey);
    return color ?: [NSColor controlBackgroundColor];
}

- (void)setFillColor:(NSColor *)color
{
    objc_setAssociatedObject(self, &PearsBoxFillColorKey, [color copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSRect bounds = self.bounds;
    if (bounds.size.width <= 0.0 || bounds.size.height <= 0.0 ||
        dirtyRect.size.width <= 0.0 || dirtyRect.size.height <= 0.0 ||
        CGRectGetMaxX(bounds) <= CGRectGetMinX(dirtyRect) ||
        CGRectGetMaxX(dirtyRect) <= CGRectGetMinX(bounds) ||
        CGRectGetMaxY(bounds) <= CGRectGetMinY(dirtyRect) ||
        CGRectGetMaxY(dirtyRect) <= CGRectGetMinY(bounds)) return;

    if (![self isTransparent]) {
        [[self fillColor] setFill];
        NSRectFill(NSMakeRect(MAX(bounds.origin.x, dirtyRect.origin.x),
                              MAX(bounds.origin.y, dirtyRect.origin.y),
                              MAX(0.0, MIN(CGRectGetMaxX(bounds), CGRectGetMaxX(dirtyRect)) -
                                        MAX(bounds.origin.x, dirtyRect.origin.x)),
                              MAX(0.0, MIN(CGRectGetMaxY(bounds), CGRectGetMaxY(dirtyRect)) -
                                        MAX(bounds.origin.y, dirtyRect.origin.y))));
    }

    NSBorderType type = [self borderType];
    NSRect title = [self titleRect];
    NSString *titleText = [self title];
    if (titleText.length > 0 && title.size.width > 0.0 && title.size.height > 0.0) {
        CGContextRef context = [NSGraphicsContext currentContext].CGContext;
        CTFontRef font = PearsBoxCreateTitleFont(self);
        CTLineRef line = PearsBoxCreateTitleLine(titleText, font);
        if (context != NULL && font != NULL && line != NULL) {
            double ascent = 0.0, descent = 0.0, leading = 0.0;
            (void)CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
            CGContextSaveGState(context);
            CGContextClipToRect(context, title);
            [[NSColor textColor] setFill];
            CGContextSetTextPosition(context, title.origin.x + 4.0,
                title.origin.y + (title.size.height - ascent - descent - leading) * 0.5 + descent);
            CTLineDraw(line, context);
            CGContextRestoreGState(context);
        }
        if (line != NULL) CFRelease(line);
        if (font != NULL) CFRelease(font);
    }
    if (type == PearsBoxNoBorder) return;
    NSRect frame = [self borderRect];
    if (frame.size.width <= 0.0 || frame.size.height <= 0.0) return;
    [[self borderColor] setStroke];
    double width = MAX(1.0, [self borderWidth]);
    NSTitlePosition position = [self titlePosition];
    BOOL topTitle = position >= PearsBoxAboveTop && position <= PearsBoxBelowTop;
    BOOL bottomTitle = position >= PearsBoxAboveBottom && position <= PearsBoxBelowBottom;
    double minX = frame.origin.x + width * 0.5;
    double maxX = frame.origin.x + frame.size.width - width * 0.5;
    double minY = frame.origin.y + width * 0.5;
    double maxY = frame.origin.y + frame.size.height - width * 0.5;
    NSBezierPath *edge = [NSBezierPath bezierPath];
    edge.lineWidth = width;
    [edge moveToPoint:NSMakePoint(minX, minY)];
    [edge lineToPoint:NSMakePoint(maxX, minY)];
    [edge moveToPoint:NSMakePoint(maxX, minY)];
    [edge lineToPoint:NSMakePoint(maxX, maxY)];
    [edge moveToPoint:NSMakePoint(maxX, maxY)];
    if (topTitle && title.size.width > 0.0) {
        [edge lineToPoint:NSMakePoint(title.origin.x + title.size.width + 3.0, maxY)];
        [edge moveToPoint:NSMakePoint(title.origin.x - 3.0, maxY)];
        [edge lineToPoint:NSMakePoint(minX, maxY)];
    } else {
        [edge lineToPoint:NSMakePoint(minX, maxY)];
    }
    [edge moveToPoint:NSMakePoint(minX, maxY)];
    if (bottomTitle && title.size.width > 0.0) {
        [edge lineToPoint:NSMakePoint(title.origin.x - 3.0, minY)];
        [edge moveToPoint:NSMakePoint(title.origin.x + title.size.width + 3.0, minY)];
        [edge lineToPoint:NSMakePoint(maxX, minY)];
    } else {
        [edge lineToPoint:NSMakePoint(maxX, minY)];
    }
    [edge stroke];
    if (type == PearsBoxBezelBorder || type == PearsBoxGrooveBorder) {
        NSRect inner = NSMakeRect(frame.origin.x + width, frame.origin.y + width,
                                  MAX(0.0, frame.size.width - width * 2.0),
                                  MAX(0.0, frame.size.height - width * 2.0));
        if (inner.size.width > 0.0 && inner.size.height > 0.0) {
            NSBezierPath *innerPath = [NSBezierPath bezierPathWithRect:inner];
            innerPath.lineWidth = 1.0;
            [innerPath stroke];
        }
    }
}

@end
