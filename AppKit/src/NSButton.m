// SPDX-License-Identifier: MIT
#import <AppKit/NSButton.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSEvent.h>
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
static char PearsButtonAlternateTitleKey;
static char PearsButtonStateKey;
static char PearsButtonBorderedKey;
static char PearsButtonImageKey;
static char PearsButtonAlternateImageKey;
static char PearsButtonImagePositionKey;
static char PearsButtonTrackingKey;
static char PearsButtonPressedInsideKey;

static BOOL PearsButtonPointerIsInside(NSButton *button, NSEvent *event)
{
    NSPoint local = [button convertPoint:event.locationInWindow fromView:nil];
    return NSPointInRect(local, button.bounds);
}

static void PearsButtonUpdateTracking(NSButton *button, BOOL active, BOOL inside)
{
    BOOL oldActive = [objc_getAssociatedObject(button, &PearsButtonTrackingKey) boolValue];
    BOOL oldInside = [objc_getAssociatedObject(button, &PearsButtonPressedInsideKey) boolValue];
    if (active)
        objc_setAssociatedObject(button, &PearsButtonTrackingKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    else
        objc_setAssociatedObject(button, &PearsButtonTrackingKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (inside)
        objc_setAssociatedObject(button, &PearsButtonPressedInsideKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    else
        objc_setAssociatedObject(button, &PearsButtonPressedInsideKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (oldActive != active || oldInside != inside)
        [button setNeedsDisplay:YES];
}

@implementation NSButton

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        self.title = @"";
        self.state = 0;
        self.bordered = YES;
        self.imagePosition = NSImageLeft;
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

- (NSString *)alternateTitle
{
    return objc_getAssociatedObject(self, &PearsButtonAlternateTitleKey) ?: @"";
}

- (void)setAlternateTitle:(NSString *)title
{
    objc_setAssociatedObject(self, &PearsButtonAlternateTitleKey, title,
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

- (NSImage *)alternateImage
{
    return objc_getAssociatedObject(self, &PearsButtonAlternateImageKey);
}

- (void)setAlternateImage:(NSImage *)image
{
    objc_setAssociatedObject(self, &PearsButtonAlternateImageKey, image,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSCellImagePosition)imagePosition
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsButtonImagePositionKey);
    return value == nil ? NSImageLeft : (NSCellImagePosition)value.unsignedIntegerValue;
}

- (void)setImagePosition:(NSCellImagePosition)position
{
    if (position > NSImageTrailing)
        return;
    objc_setAssociatedObject(self, &PearsButtonImagePositionKey, @(position),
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
    if ([objc_getAssociatedObject(self, &PearsButtonPressedInsideKey) boolValue]) {
        CGContextSaveGState(context);
        CGContextSetRGBFillColor(context, 0.0, 0.0, 0.0, 0.12);
        NSRectFill(bounds);
        CGContextRestoreGState(context);
    }
    NSCellImagePosition imagePosition = self.imagePosition;
    NSImage *image = self.state != 0 && self.alternateImage != nil ?
        self.alternateImage : self.image;
    BOOL imagePositionSupported = imagePosition == NSImageOnly ||
        imagePosition == NSImageLeft || imagePosition == NSImageRight ||
        imagePosition == NSImageLeading || imagePosition == NSImageTrailing;
    if (!imagePositionSupported)
        image = nil;
    BOOL titleVisible = imagePosition != NSImageOnly;
    BOOL imageOnRight = imagePosition == NSImageRight ||
                        imagePosition == NSImageTrailing;
    // TODO: Lay out vertical and overlapping image positions in the renderer.
    double inset = self.isBordered ? 5.0 : 2.0;
    double textLeft = bounds.origin.x + inset;
    if (image != nil && image.isValid && image.size.width > 0.0 &&
        image.size.height > 0.0) {
        double side = fmin(16.0, fmin(image.size.width, image.size.height));
        double imageX = imageOnRight ? NSMaxX(bounds) - inset - side :
                                       bounds.origin.x + inset;
        double imageY = bounds.origin.y + (bounds.size.height - side) / 2.0;
        [image drawInRect:NSMakeRect(imageX, imageY, side, side)
                 fromRect:NSZeroRect
                operation:NSCompositeSourceOver
                 fraction:1.0];
        if (imageOnRight)
            textLeft = bounds.origin.x + inset;
        else
            textLeft = imageX + side + 5.0;
    }

    NSString *alternateTitle = self.alternateTitle;
    NSString *title = self.state != 0 && alternateTitle.length > 0 ?
        alternateTitle : self.title;
    if (!titleVisible)
        title = @"";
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

- (void)mouseDown:(NSEvent *)event
{
    if (!self.isEnabled || event == nil)
        return;
    PearsButtonUpdateTracking(self, YES, PearsButtonPointerIsInside(self, event));
}

- (void)mouseDragged:(NSEvent *)event
{
    if (![objc_getAssociatedObject(self, &PearsButtonTrackingKey) boolValue] ||
        event == nil)
        return;
    PearsButtonUpdateTracking(self, YES, PearsButtonPointerIsInside(self, event));
}

- (void)mouseUp:(NSEvent *)event
{
    if (![objc_getAssociatedObject(self, &PearsButtonTrackingKey) boolValue])
        return;
    BOOL shouldActivate = self.isEnabled && event != nil &&
        PearsButtonPointerIsInside(self, event);
    PearsButtonUpdateTracking(self, NO, NO);
    if (shouldActivate)
        [self performClick:event];
}

@end
