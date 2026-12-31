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
static char PearsBoxBorderWidthSetKey;
static char PearsBoxCornerRadiusKey;
static char PearsBoxTransparentKey;
static char PearsBoxBorderColorKey;
static char PearsBoxFillColorKey;
static char PearsBoxTitleFontKey;

enum { PearsBoxNoBorder = 0, PearsBoxLineBorder = 1, PearsBoxBezelBorder = 2,
       PearsBoxGrooveBorder = 3 };
enum { PearsBoxNoTitle = 0, PearsBoxAboveTop = 1, PearsBoxAtTop = 2,
       PearsBoxBelowTop = 3, PearsBoxAboveBottom = 4, PearsBoxAtBottom = 5,
       PearsBoxBelowBottom = 6 };

enum { PearsBoxProviderStandard = 0, PearsBoxProviderSeparator = 1,
       PearsBoxProviderOldStyle = 2, PearsBoxProviderCustom = 3 };

static NSRect PearsBoxBorderRectForStyle(NSBox *box, NSInteger style);
static NSRect PearsBoxTitleRectForStyle(NSBox *box, NSInteger style);
static void PearsBoxDrawForStyle(NSBox *box, NSRect dirtyRect, NSInteger style);

@interface PearsNSBoxVisualProvider : NSObject
@property (nonatomic, weak) NSBox *box;
- (NSRect)borderRect;
- (NSRect)titleRect;
- (void)drawRect:(NSRect)dirtyRect;
- (NSInteger)visualStyle;
@end

@interface PearsNSBoxSeparatorVisualProvider : PearsNSBoxVisualProvider
@end

@interface PearsNSBoxOldStyleVisualProvider : PearsNSBoxVisualProvider
@end

@interface PearsNSBoxCustomVisualProvider : PearsNSBoxVisualProvider
@end

@interface NSBox (PearsVisualProviderPrivate)
+ (Class)_visualProviderClassForBoxType:(NSBoxType)type;
- (id)_visualProviderForBoxType:(NSBoxType)type;
- (id)_visualProvider;
- (void)_refreshVisualProvider;
- (void)_invalidateConfiguration;
@end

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

static NSColor *PearsBoxSystemColor(NSString *name, NSColor *fallback)
{
    SEL selector = NSSelectorFromString(name);
    if ([NSColor respondsToSelector:selector]) {
        id color = ((id (*)(id, SEL))objc_msgSend)([NSColor class], selector);
        if ([color isKindOfClass:[NSColor class]])
            return color;
    }
    return fallback;
}

static CTFontRef PearsBoxCreateTitleFont(NSBox *box, NSInteger style)
{
    id font = [box titleFont];
    double size = [font respondsToSelector:@selector(pointSize)] ?
        ((double (*)(id, SEL))objc_msgSend)(font, @selector(pointSize)) :
        (style == PearsBoxProviderOldStyle ? 12.0 : 13.0);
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

@implementation PearsNSBoxVisualProvider
- (NSInteger)visualStyle { return PearsBoxProviderStandard; }
- (NSRect)borderRect
{
    return PearsBoxBorderRectForStyle(self.box, self.visualStyle);
}
- (NSRect)titleRect
{
    return PearsBoxTitleRectForStyle(self.box, self.visualStyle);
}
- (void)drawRect:(NSRect)dirtyRect
{
    PearsBoxDrawForStyle(self.box, dirtyRect, self.visualStyle);
}
@end

@implementation PearsNSBoxSeparatorVisualProvider
- (NSInteger)visualStyle { return PearsBoxProviderSeparator; }
@end

@implementation PearsNSBoxOldStyleVisualProvider
- (NSInteger)visualStyle { return PearsBoxProviderOldStyle; }
@end

@implementation PearsNSBoxCustomVisualProvider
- (NSInteger)visualStyle { return PearsBoxProviderCustom; }
@end

static NSRect PearsBoxBorderRectForStyle(NSBox *box, NSInteger style)
{
    NSRect bounds = box.bounds;
    if ([box boxType] == NSBoxSeparator &&
        style == PearsBoxProviderSeparator) {
        // A separator's visual border is a one-point horizontal rule, not a
        // four-sided box. Its long axis follows the box's available width.
        double y = bounds.origin.y + floor(MAX(0.0, bounds.size.height) * 0.5);
        return NSMakeRect(bounds.origin.x, y,
                          MAX(0.0, bounds.size.width),
                          MIN(1.0, MAX(0.0, bounds.size.height)));
    }
    double inset = [box borderType] == PearsBoxNoBorder ? 0.0 :
        MAX(0.0, box.borderWidth);
    inset = MIN(inset, MIN(bounds.size.width, bounds.size.height) * 0.5);
    if (style == PearsBoxProviderOldStyle &&
        [box borderType] != PearsBoxNoBorder)
        inset = MIN(MIN(bounds.size.width, bounds.size.height) * 0.5,
                    MAX(inset, 2.0));
    return NSMakeRect(bounds.origin.x + inset, bounds.origin.y + inset,
        MAX(0.0, bounds.size.width - inset * 2.0),
        MAX(0.0, bounds.size.height - inset * 2.0));
}

static NSRect PearsBoxTitleRectForStyle(NSBox *box, NSInteger style)
{
    NSString *title = box.title;
    NSRect bounds = box.bounds;
    if (title.length == 0 || box.titlePosition == PearsBoxNoTitle ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0)
        return NSZeroRect;

    CTFontRef font = PearsBoxCreateTitleFont(box, style);
    if (font == NULL)
        return NSZeroRect;
    CTLineRef line = PearsBoxCreateTitleLine(title, font);
    double ascent = 0.0, descent = 0.0, leading = 0.0;
    double measuredWidth = line == NULL ? 0.0 :
        CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
    if (line != NULL) CFRelease(line);
    CFRelease(font);

    double horizontalPad = style == PearsBoxProviderOldStyle ? 6.0 : 8.0;
    double verticalPad = style == PearsBoxProviderOldStyle ? 2.0 : 0.0;
    double titleWidth = MIN(bounds.size.width,
        MAX(horizontalPad, measuredWidth + horizontalPad));
    double titleHeight = MIN(bounds.size.height,
        MAX(1.0, ascent + descent + leading + verticalPad));
    double top = bounds.origin.y + bounds.size.height;
    double borderInset = [box borderType] == PearsBoxNoBorder ? 0.0 :
        MAX(0.0, NSMinX(PearsBoxBorderRectForStyle(box, style)) -
                   NSMinX(bounds));
    double y = top - titleHeight;
    switch (box.titlePosition) {
    case PearsBoxAtTop: y = top - borderInset - titleHeight * 0.75; break;
    case PearsBoxBelowTop: y = top - borderInset - titleHeight * 2.0; break;
    case PearsBoxAboveBottom: y = bounds.origin.y + borderInset; break;
    case PearsBoxAtBottom:
        y = bounds.origin.y + borderInset - titleHeight * 0.25;
        break;
    case PearsBoxBelowBottom:
        y = bounds.origin.y + borderInset - titleHeight;
        break;
    default: break;
    }
    y = MAX(bounds.origin.y, MIN(y, top - titleHeight));

    double left = bounds.origin.x + horizontalPad * 0.5;
    double right = bounds.origin.x + bounds.size.width -
                   horizontalPad * 0.5 - titleWidth;
    double x = left;
    switch (box.titleCell.alignment) {
    case 1: x = right; break;
    case 2: x = bounds.origin.x + (bounds.size.width - titleWidth) * 0.5; break;
    default: break;
    }
    x = MAX(bounds.origin.x, MIN(x,
        bounds.origin.x + MAX(0.0, bounds.size.width - titleWidth)));
    titleWidth = MIN(titleWidth, MAX(0.0,
        bounds.origin.x + bounds.size.width - x));
    return NSMakeRect(x, y, titleWidth, titleHeight);
}

static void PearsBoxDrawForStyle(NSBox *box, NSRect dirtyRect, NSInteger style)
{
    NSRect bounds = box.bounds;
    if (bounds.size.width <= 0.0 || bounds.size.height <= 0.0 ||
        dirtyRect.size.width <= 0.0 || dirtyRect.size.height <= 0.0 ||
        CGRectGetMaxX(bounds) <= CGRectGetMinX(dirtyRect) ||
        CGRectGetMaxX(dirtyRect) <= CGRectGetMinX(bounds) ||
        CGRectGetMaxY(bounds) <= CGRectGetMinY(dirtyRect) ||
        CGRectGetMaxY(dirtyRect) <= CGRectGetMinY(bounds))
        return;

    if (!box.isTransparent) {
        [box.fillColor setFill];
        double minX = MAX(bounds.origin.x, dirtyRect.origin.x);
        double minY = MAX(bounds.origin.y, dirtyRect.origin.y);
        double maxX = MIN(CGRectGetMaxX(bounds), CGRectGetMaxX(dirtyRect));
        double maxY = MIN(CGRectGetMaxY(bounds), CGRectGetMaxY(dirtyRect));
        NSRectFill(NSMakeRect(minX, minY, MAX(0.0, maxX - minX),
                             MAX(0.0, maxY - minY)));
    }

    NSRect title = PearsBoxTitleRectForStyle(box, style);
    NSString *titleText = box.title;
    if (titleText.length > 0 && title.size.width > 0.0 &&
        title.size.height > 0.0) {
        CGContextRef context = [NSGraphicsContext currentContext].CGContext;
        CTFontRef font = PearsBoxCreateTitleFont(box, style);
        CTLineRef line = PearsBoxCreateTitleLine(titleText, font);
        if (context != NULL && font != NULL && line != NULL) {
            double ascent = 0.0, descent = 0.0, leading = 0.0;
            double lineWidth = CTLineGetTypographicBounds(line, &ascent,
                                                           &descent, &leading);
            double textX = title.origin.x + 4.0;
            double availableWidth = MAX(0.0, title.size.width - 8.0);
            if (box.titleCell.alignment == 1)
                textX += MAX(0.0, availableWidth - lineWidth);
            else if (box.titleCell.alignment == 2)
                textX += MAX(0.0, (availableWidth - lineWidth) * 0.5);
            CGContextSaveGState(context);
            CGContextClipToRect(context, title);
            [[NSColor textColor] setFill];
            CGContextSetTextPosition(context, textX,
                title.origin.y + (title.size.height - ascent - descent - leading) * 0.5 + descent);
            CTLineDraw(line, context);
            CGContextRestoreGState(context);
        }
        if (line != NULL) CFRelease(line);
        if (font != NULL) CFRelease(font);
    }

    if ([box boxType] == NSBoxSeparator &&
        style == PearsBoxProviderSeparator) {
        if (bounds.size.width > 0.0 && bounds.size.height > 0.0) {
            NSBezierPath *rule = [NSBezierPath bezierPath];
            rule.lineWidth = 1.0;
            double y = bounds.origin.y +
                floor(MAX(0.0, bounds.size.height) * 0.5) + 0.5;
            [rule moveToPoint:NSMakePoint(bounds.origin.x, y)];
            [rule lineToPoint:NSMakePoint(NSMaxX(bounds), y)];
            [box.borderColor setStroke];
            [rule stroke];
        }
        return;
    }
    if (box.borderType == PearsBoxNoBorder)
        return;
    NSRect frame = PearsBoxBorderRectForStyle(box, style);
    if (frame.size.width <= 0.0 || frame.size.height <= 0.0)
        return;
    [box.borderColor setStroke];
    double width = MAX(1.0, box.borderWidth);
    BOOL topTitle = box.titlePosition >= PearsBoxAboveTop &&
                    box.titlePosition <= PearsBoxBelowTop;
    BOOL bottomTitle = box.titlePosition >= PearsBoxAboveBottom &&
                       box.titlePosition <= PearsBoxBelowBottom;
    double minX = frame.origin.x + width * 0.5;
    double maxX = frame.origin.x + frame.size.width - width * 0.5;
    double minY = frame.origin.y + width * 0.5;
    double maxY = frame.origin.y + frame.size.height - width * 0.5;
    NSBezierPath *edge = [NSBezierPath bezierPath];
    edge.lineWidth = width;
    double radius = MIN(box.cornerRadius, MIN(maxX - minX, maxY - minY) * 0.5);
    if (radius > 0.0 && !topTitle && !bottomTitle) {
        // Cubic approximation of a quarter circle (kappa = 4*(sqrt(2)-1)/3).
        double k = radius * 0.5522847498307936;
        [edge moveToPoint:NSMakePoint(minX + radius, minY)];
        [edge lineToPoint:NSMakePoint(maxX - radius, minY)];
        [edge curveToPoint:NSMakePoint(maxX, minY + radius)
            controlPoint1:NSMakePoint(maxX - radius + k, minY)
            controlPoint2:NSMakePoint(maxX, minY + radius - k)];
        [edge lineToPoint:NSMakePoint(maxX, maxY - radius)];
        [edge curveToPoint:NSMakePoint(maxX - radius, maxY)
            controlPoint1:NSMakePoint(maxX, maxY - radius + k)
            controlPoint2:NSMakePoint(maxX - radius + k, maxY)];
        [edge lineToPoint:NSMakePoint(minX + radius, maxY)];
        [edge curveToPoint:NSMakePoint(minX, maxY - radius)
            controlPoint1:NSMakePoint(minX + radius - k, maxY)
            controlPoint2:NSMakePoint(minX, maxY - radius + k)];
        [edge lineToPoint:NSMakePoint(minX, minY + radius)];
        [edge curveToPoint:NSMakePoint(minX + radius, minY)
            controlPoint1:NSMakePoint(minX, minY + radius - k)
            controlPoint2:NSMakePoint(minX + radius - k, minY)];
    } else {
        [edge moveToPoint:NSMakePoint(minX, minY)];
        [edge lineToPoint:NSMakePoint(maxX, minY)];
        [edge moveToPoint:NSMakePoint(maxX, minY)];
        [edge lineToPoint:NSMakePoint(maxX, maxY)];
    }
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
    if (box.borderType == PearsBoxBezelBorder ||
        box.borderType == PearsBoxGrooveBorder) {
        NSRect inner = NSMakeRect(frame.origin.x + width, frame.origin.y + width,
            MAX(0.0, frame.size.width - width * 2.0),
            MAX(0.0, frame.size.height - width * 2.0));
        if (inner.size.width > 0.0 && inner.size.height > 0.0) {
            NSBezierPath *innerPath = [NSBezierPath bezierPathWithRect:inner];
            innerPath.lineWidth = 1.0;
            if (box.borderType == PearsBoxBezelBorder) {
                [[NSColor darkGrayColor] setStroke];
            } else {
                [[NSColor lightGrayColor] setStroke];
            }
            [innerPath stroke];
        }
    }
}

@implementation NSBox

- (instancetype)initWithFrame:(NSRect)frame
{
    return [super initWithFrame:frame];
}

+ (Class)_visualProviderClassForBoxType:(NSBoxType)type
{
    switch (type) {
    case NSBoxSeparator:
        return [PearsNSBoxSeparatorVisualProvider class];
    case NSBoxOldStyle:
        return [PearsNSBoxOldStyleVisualProvider class];
    case NSBoxCustom:
        return [PearsNSBoxCustomVisualProvider class];
    case NSBoxPrimary:
    case NSBoxSecondary:
    default:
        return [PearsNSBoxVisualProvider class];
    }
}

- (id)_visualProviderForBoxType:(NSBoxType)type
{
    // Use the local providers deliberately: private Tahoe provider classes are
    // runtime-version-specific and are not part of this clean-room ABI.
    Class providerClass = [[self class] _visualProviderClassForBoxType:type];
    PearsNSBoxVisualProvider *currentProvider =
        (PearsNSBoxVisualProvider *)_visualProvider;
    if (currentProvider == nil ||
        ![currentProvider isKindOfClass:providerClass]) {
        PearsNSBoxVisualProvider *provider = [[providerClass alloc] init];
        provider.box = self;
        _visualProvider = (id<NSBoxVisualProvider>)provider;
    }
    return _visualProvider;
}

- (id)_visualProvider
{
    return [self _visualProviderForBoxType:[self boxType]];
}

- (NSBoxType)boxType { return (NSBoxType)PearsBoxInteger(self, &PearsBoxTypeKey); }
- (void)setBoxType:(NSBoxType)value
{
    // Tahoe stores boxType in a three-bit field and avoids invalidating the
    // provider when the normalized value has not changed.
    value &= 0x7;
    if ([self boxType] == value)
        return;
    PearsBoxSetInteger(self, &PearsBoxTypeKey, value);
    [self _refreshVisualProvider];
    [self _invalidateConfiguration];
    [self _layoutContentViewIfLegacy];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}
- (NSBorderType)borderType { return (NSBorderType)PearsBoxInteger(self, &PearsBoxBorderTypeKey); }
- (void)setBorderType:(NSBorderType)value
{
    // The ABI bitfield reserves exactly two bits for borderType.
    value &= 0x3;
    if ([self borderType] == value)
        return;
    PearsBoxSetInteger(self, &PearsBoxBorderTypeKey, value);
    [self _invalidateConfiguration];
    [self _layoutContentViewIfLegacy];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}
- (NSTitlePosition)titlePosition { return (NSTitlePosition)PearsBoxInteger(self, &PearsBoxTitlePositionKey); }
- (void)setTitlePosition:(NSTitlePosition)value
{
    value &= 0x7;
    if ([self titlePosition] == value)
        return;
    PearsBoxSetInteger(self, &PearsBoxTitlePositionKey, value);
    [self _invalidateConfiguration];
    [self _layoutContentViewIfLegacy];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}
- (NSSize)contentViewMargins
{
    return _offsets;
}
- (void)setContentViewMargins:(NSSize)margins
{
    if (!isfinite(margins.width) || margins.width < 0.0)
        margins.width = 0.0;
    if (!isfinite(margins.height) || margins.height < 0.0)
        margins.height = 0.0;
    if (NSEqualSizes(_offsets, margins))
        return;
    _offsets = margins;
    [self _invalidateConfiguration];
    [self _layoutContentViewIfLegacy];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}
- (NSView *)contentView { return _contentView; }
- (void)setContentView:(NSView *)view
{
    if (_contentView == view) return;
    [_contentView removeFromSuperview];
    _contentView = view;
    if (view != nil) {
        [self addSubview:view];
        [self _layoutContentViewIfLegacy];
    }
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

// Legacy NSBox content is inset from bounds by contentViewMargins. Keep this
// in one helper so explicit layout and geometry changes share the same clamp.
- (void)_layoutContentViewIfLegacy
{
    NSView *contentView = _contentView;
    if (contentView == nil)
        return;
    NSSize margins = _offsets;
    NSRect bounds = self.bounds;
    NSRect border = [self borderRect];
    NSRect title = [self titleRect];
    double horizontalInset = margins.width +
        MAX(0.0, border.origin.x - bounds.origin.x);
    double verticalInset = margins.height +
        MAX(0.0, border.origin.y - bounds.origin.y);
    double rightInset = margins.width +
        MAX(0.0, NSMaxX(bounds) - NSMaxX(border));
    double topInset = margins.height +
        MAX(0.0, NSMaxY(bounds) - NSMaxY(border));
    // Keep content below a title that occupies the top edge, but do not
    // steal content space for titles placed at the bottom of the box.
    BOOL titleAtTop = self.titlePosition >= PearsBoxAboveTop &&
                      self.titlePosition <= PearsBoxBelowTop;
    if (titleAtTop && title.size.width > 0.0 &&
        title.origin.y + title.size.height >= NSMaxY(border) - 1.0)
        topInset += title.size.height * 0.5;
    NSRect frame = NSMakeRect(bounds.origin.x + horizontalInset,
                              bounds.origin.y + verticalInset,
                              MAX(0.0, bounds.size.width -
                                  horizontalInset - rightInset),
                              MAX(0.0, bounds.size.height -
                                  verticalInset - topInset));
    if (!NSEqualRects(contentView.frame, frame))
        [contentView setFrame:frame];
}

- (void)layout
{
    [self _layoutContentViewIfLegacy];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self _layoutContentViewIfLegacy];
    [self setNeedsLayout:YES];
}

- (void)setBounds:(NSRect)bounds
{
    [super setBounds:bounds];
    [self _layoutContentViewIfLegacy];
    [self setNeedsLayout:YES];
}

- (NSString *)title { return objc_getAssociatedObject(self, &PearsBoxTitleKey); }
- (NSCell *)titleCell
{
    NSCell *cell = _titleCell;
    if (cell == nil) {
        cell = [[NSCell alloc] initTextCell:[self title] ?: @""];
        cell.font = objc_getAssociatedObject(self, &PearsBoxTitleFontKey);
        _titleCell = cell;
    }
    return cell;
}
- (void)setTitle:(NSString *)title
{
    NSString *normalizedTitle = [title copy] ?: @"";
    if ([[self title] isEqualToString:normalizedTitle])
        return;
    objc_setAssociatedObject(self, &PearsBoxTitleKey, normalizedTitle,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _invalidateConfiguration];
    NSCell *cell = _titleCell;
    if (cell != nil) {
        cell.title = normalizedTitle;
        // NSCell's title setter does not consistently preserve NSBox's title
        // presentation defaults, so keep the lazily-created title cell aligned.
        cell.alignment = 0;
        cell.font = objc_getAssociatedObject(self, &PearsBoxTitleFontKey);
    }
    [self _layoutContentViewIfLegacy];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}
- (void)setTitleWithMnemonic:(NSString *)title
{
    // Tahoe forwards mnemonic processing to NSString before assigning title.
    // Keep this optional selector dynamic for Foundation implementations that
    // do not provide mnemonic parsing.
    NSString *resolvedTitle = title ?: @"";
    SEL selector = NSSelectorFromString(@"stringByRemovingMnemonic");
    if ([resolvedTitle respondsToSelector:selector])
        resolvedTitle = ((id (*)(id, SEL))objc_msgSend)(resolvedTitle, selector);
    [self setTitle:resolvedTitle];
}
- (id)titleFont
{
    NSCell *cell = _titleCell;
    return cell != nil ? cell.font :
        objc_getAssociatedObject(self, &PearsBoxTitleFontKey);
}
- (void)setTitleFont:(id)font
{
    objc_setAssociatedObject(self, &PearsBoxTitleFontKey, font,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSCell *cell = _titleCell;
    if (cell != nil)
        cell.font = font;
    [self _invalidateConfiguration];
    [self _layoutContentViewIfLegacy];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}
- (double)borderWidth
{
    if (objc_getAssociatedObject(self, &PearsBoxBorderWidthSetKey) != nil)
        return PearsBoxDouble(self, &PearsBoxBorderWidthKey);
    return [self boxType] == NSBoxOldStyle ? 2.0 : 1.0;
}
- (void)setBorderWidth:(double)value
{
    if (!isfinite(value) || value < 0.0) value = 0.0;
    if (fabs([self borderWidth] - value) < 1e-9)
        return;
    PearsBoxSetDouble(self, &PearsBoxBorderWidthKey, value);
    objc_setAssociatedObject(self, &PearsBoxBorderWidthSetKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _invalidateConfiguration];
    [self _layoutContentViewIfLegacy];
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}
- (double)cornerRadius { return PearsBoxDouble(self, &PearsBoxCornerRadiusKey); }
- (void)setCornerRadius:(double)value
{
    if (!isfinite(value) || value < 0.0) value = 0.0;
    if (fabs([self cornerRadius] - value) < 1e-9)
        return;
    PearsBoxSetDouble(self, &PearsBoxCornerRadiusKey, value);
    [self _invalidateConfiguration];
    [self setNeedsDisplay:YES];
}
- (BOOL)isTransparent { return [objc_getAssociatedObject(self, &PearsBoxTransparentKey) boolValue]; }
- (void)setTransparent:(BOOL)value
{
    if (self.isTransparent == value)
        return;
    objc_setAssociatedObject(self, &PearsBoxTransparentKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _invalidateConfiguration];
    [self setNeedsDisplay:YES];
}

- (NSRect)borderRect { return [(id)[self _visualProvider] borderRect]; }

- (NSRect)titleRect { return [(id)[self _visualProvider] titleRect]; }

- (NSColor *)borderColor
{
    NSColor *color = objc_getAssociatedObject(self, &PearsBoxBorderColorKey);
    if (color != nil)
        return color;
    if ([self boxType] == NSBoxSeparator)
        return PearsBoxSystemColor(@"separatorColor", [NSColor grayColor]);
    if ([self boxType] == NSBoxPrimary)
        return PearsBoxSystemColor(@"controlAccentColor", [NSColor grayColor]);
    return [NSColor grayColor];
}

- (void)setBorderColor:(NSColor *)color
{
    if ((color == nil && objc_getAssociatedObject(self, &PearsBoxBorderColorKey) == nil) ||
        [objc_getAssociatedObject(self, &PearsBoxBorderColorKey) isEqual:color])
        return;
    objc_setAssociatedObject(self, &PearsBoxBorderColorKey, [color copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _invalidateConfiguration];
    [self setNeedsDisplay:YES];
}

- (NSColor *)fillColor
{
    NSColor *color = objc_getAssociatedObject(self, &PearsBoxFillColorKey);
    if (color != nil)
        return color;
    if ([self boxType] == NSBoxSecondary)
        return PearsBoxSystemColor(@"underPageBackgroundColor",
                                   [NSColor controlBackgroundColor]);
    return PearsBoxSystemColor(@"controlBackgroundColor", [NSColor grayColor]);
}

- (void)setFillColor:(NSColor *)color
{
    if ((color == nil && objc_getAssociatedObject(self, &PearsBoxFillColorKey) == nil) ||
        [objc_getAssociatedObject(self, &PearsBoxFillColorKey) isEqual:color])
        return;
    objc_setAssociatedObject(self, &PearsBoxFillColorKey, [color copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _invalidateConfiguration];
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    [(id)[self _visualProvider] drawRect:dirtyRect];
}

- (void)_refreshVisualProvider
{
    _visualProvider = nil;
    (void)[self _visualProvider];
}

- (void)_invalidateConfiguration
{
    // Tahoe rebuilds provider configuration on these mutations. The compact
    // provider used here derives metrics from NSBox directly, so invalidating
    // the cached geometry and scheduling both layout and paint is sufficient.
    _borderRect = NSZeroRect;
    _titleRect = NSZeroRect;
    [self setNeedsLayout:YES];
    [self setNeedsDisplay:YES];
}

- (void)viewDidChangeEffectiveAppearance
{
    [super viewDidChangeEffectiveAppearance];
    [self _invalidateConfiguration];
}

@end
