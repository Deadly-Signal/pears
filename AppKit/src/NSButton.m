// SPDX-License-Identifier: MIT
#import <AppKit/NSButton.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSAttributedString.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTLine.h>
#import <CoreText/CTStringAttributes.h>
#import <CoreGraphics/CGContext.h>
#import <objc/runtime.h>
#import <math.h>

static char PearsButtonTitleKey;
static char PearsButtonStateKey;
static char PearsButtonBorderedKey;
static char PearsButtonImageKey;

@implementation NSButton

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        self.title = @"";
        self.state = 0;
        self.bordered = YES;
    }
    return self;
}

- (NSString *)title
{
    return objc_getAssociatedObject(self, &PearsButtonTitleKey) ?: @"";
}

- (void)setTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsButtonTitleKey, title,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSInteger)state
{
    return [objc_getAssociatedObject(self, &PearsButtonStateKey) integerValue];
}

- (void)setState:(NSInteger)state
{
    objc_setAssociatedObject(self, &PearsButtonStateKey, @(state),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (BOOL)isBordered
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonBorderedKey);
    return value == nil || value.boolValue;
}

- (void)setBordered:(BOOL)bordered
{
    objc_setAssociatedObject(self, &PearsButtonBorderedKey, @(bordered),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSImage *)image
{
    return objc_getAssociatedObject(self, &PearsButtonImageKey);
}

- (void)setImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsButtonImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];

    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;

    NSRect bounds = self.bounds;
    NSImage *image = self.image;
    double inset = self.isBordered ? 5.0 : 2.0;
    double textLeft = bounds.origin.x + inset;
    if (image != nil && image.isValid && image.size.width > 0.0 &&
        image.size.height > 0.0) {
        double side = fmin(16.0, fmin(image.size.width, image.size.height));
        double imageX = bounds.origin.x + inset;
        double imageY = bounds.origin.y + (bounds.size.height - side) / 2.0;
        [image drawInRect:NSMakeRect(imageX, imageY, side, side)
                 fromRect:NSZeroRect
                operation:NSCompositeSourceOver
                 fraction:1.0];
        textLeft = imageX + side + 5.0;
    }

    NSString *title = self.title;
    if (title.length == 0)
        return;

    CTFontRef font = CTFontCreateUIFontForLanguage(kCTFontUIFontSystem, 13.0, NULL);
    if (font == NULL)
        return;
    NSDictionary *attributes = @{
        (__bridge id)kCTFontAttributeName: (__bridge id)font
    };
    NSAttributedString *attributed = [[NSAttributedString alloc]
        initWithString:title attributes:attributes];
    CTLineRef line = CTLineCreateWithAttributedString((__bridge CFAttributedStringRef)attributed);
    if (line != NULL) {
        double ascent = 0.0;
        double descent = 0.0;
        double leading = 0.0;
        double textWidth = CTLineGetTypographicBounds(line, &ascent, &descent, &leading);
        double availableWidth = fmax(0.0, NSMaxX(bounds) - textLeft - inset);
        double textX = image == nil ?
            bounds.origin.x + fmax(inset, (bounds.size.width - textWidth) / 2.0) : textLeft;
        double baseline = bounds.origin.y +
            (bounds.size.height - (ascent + descent + leading)) / 2.0 + descent;
        if (textWidth > availableWidth && availableWidth > 0.0) {
            CGContextSaveGState(context);
            CGContextClipToRect(context, CGRectMake(textLeft, bounds.origin.y,
                                                    availableWidth, bounds.size.height));
            textX = textLeft;
        } else {
            CGContextSaveGState(context);
        }
        CGFloat component = self.isEnabled ? 0.12 : 0.48;
        CGContextSetRGBFillColor(context, component, component, component, 1.0);
        CGContextSetTextPosition(context, textX, baseline);
        CTLineDraw(line, context);
        CGContextRestoreGState(context);
        CFRelease(line);
    }
    CFRelease(font);
}

@end
