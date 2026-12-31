// SPDX-License-Identifier: MIT
#import <AppKit/NSButtonAppearanceBasedVisualProvider.h>
#import <AppKit/NSButtonCell.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>
#import <objc/message.h>
#import <math.h>

@interface NSButtonCell (PearsVisualProviderLayout)
- (NSRect)imageRectForBounds:(NSRect)bounds;
- (NSRect)titleRectForBounds:(NSRect)bounds;
@end

@implementation NSButtonAppearanceBasedVisualProvider
+ (instancetype)visualProviderForButtonCell:(NSButtonCell *)cell
{
    NSButtonAppearanceBasedVisualProvider *provider = [[self alloc] init];
    provider.buttonCell = cell;
    return provider;
}
- (instancetype)init { return [super init]; }
- (NSButton *)button { return _button; }
- (NSButtonCell *)buttonCell { return _buttonCell; }
- (void)setButtonCell:(NSButtonCell *)cell { _buttonCell = cell; }
- (void)attachToButton:(NSButton *)button { _button = button; }
- (void)detach { _button = nil; }
- (void)layout { }
- (NSRect)imageRectForBounds:(NSRect)bounds coordinateSpace:(id)space
{
    (void)space;
    return _buttonCell == nil ? NSZeroRect : [_buttonCell imageRectForBounds:bounds];
}
- (NSRect)titleRectForBounds:(NSRect)bounds coordinateSpace:(id)space
{
    (void)space;
    return _buttonCell == nil ? bounds : [_buttonCell titleRectForBounds:bounds];
}
- (void)drawImage:(id)image withFrame:(NSRect)frame inView:(NSView *)view
{
    (void)view;
    if ([image respondsToSelector:@selector(drawInRect:)])
        ((void (*)(id, SEL, NSRect))objc_msgSend)(image, @selector(drawInRect:), frame);
}
- (void)drawBezelWithFrame:(NSRect)frame inView:(NSView *)view
{
    (void)view;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL || !isfinite(frame.origin.x) ||
        !isfinite(frame.origin.y) || !isfinite(frame.size.width) ||
        !isfinite(frame.size.height) || frame.size.width <= 0.0 ||
        frame.size.height <= 0.0)
        return;

    NSRect bezel = NSInsetRect(frame, 0.5, 0.5);
    BOOL bordered = _buttonCell == nil || _buttonCell.isBordered;
    if (!bordered || (_buttonCell != nil && _buttonCell.isTransparent))
        return;

    NSColor *fill = [NSColor controlBackgroundColor];
    if (_buttonCell != nil && !_buttonCell.isEnabled)
        fill = [NSColor colorWithCalibratedWhite:0.90 alpha:1.0];
    else if (_buttonCell != nil &&
             (_buttonCell.isHighlighted || _buttonCell.state != 0))
        fill = [NSColor selectedControlColor];

    // TODO: Match Tahoe CoreUI material artwork, including textured and recessed variants.
    NSBezelStyle style = _buttonCell == nil ? NSBezelStyleAutomatic :
        _buttonCell.bezelStyle;
    BOOL rounded = style == NSBezelStyleAutomatic ||
        style == NSRoundedBezelStyle || style == NSRoundRectBezelStyle ||
        style == NSTexturedRoundedBezelStyle || style == NSRoundedDisclosureBezelStyle;
    CGFloat radius = style == NSRoundRectBezelStyle ||
        style == NSTexturedRoundedBezelStyle ? 3.0 : 6.0;
    [fill setFill];
    if (rounded) {
        CGFloat r = fmin(radius, fmin(bezel.size.width, bezel.size.height) * 0.5);
        CGFloat x0 = bezel.origin.x, x1 = NSMaxX(bezel);
        CGFloat y0 = bezel.origin.y, y1 = NSMaxY(bezel);
        CGContextBeginPath(context);
        CGContextMoveToPoint(context, x0 + r, y0);
        CGContextAddLineToPoint(context, x1 - r, y0);
        CGContextAddArcToPoint(context, x1, y0, x1, y0 + r, r);
        CGContextAddLineToPoint(context, x1, y1 - r);
        CGContextAddArcToPoint(context, x1, y1, x1 - r, y1, r);
        CGContextAddLineToPoint(context, x0 + r, y1);
        CGContextAddArcToPoint(context, x0, y1, x0, y1 - r, r);
        CGContextAddLineToPoint(context, x0, y0 + r);
        CGContextAddArcToPoint(context, x0, y0, x0 + r, y0, r);
        CGContextClosePath(context);
        CGContextFillPath(context);
    } else {
        CGContextFillRect(context, bezel);
    }
    CGContextSetRGBStrokeColor(context, 0.38, 0.38, 0.40, 1.0);
    CGContextSetLineWidth(context, 1.0);
    if (rounded) {
        CGFloat r = fmin(radius, fmin(bezel.size.width, bezel.size.height) * 0.5);
        CGFloat x0 = bezel.origin.x, x1 = NSMaxX(bezel);
        CGFloat y0 = bezel.origin.y, y1 = NSMaxY(bezel);
        CGContextBeginPath(context);
        CGContextMoveToPoint(context, x0 + r, y0);
        CGContextAddLineToPoint(context, x1 - r, y0);
        CGContextAddArcToPoint(context, x1, y0, x1, y0 + r, r);
        CGContextAddLineToPoint(context, x1, y1 - r);
        CGContextAddArcToPoint(context, x1, y1, x1 - r, y1, r);
        CGContextAddLineToPoint(context, x0 + r, y1);
        CGContextAddArcToPoint(context, x0, y1, x0, y1 - r, r);
        CGContextAddLineToPoint(context, x0, y0 + r);
        CGContextAddArcToPoint(context, x0, y0, x0 + r, y0, r);
        CGContextClosePath(context);
        CGContextStrokePath(context);
    } else {
        CGContextStrokeRect(context, bezel);
    }
}
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view
{
    NSImage *image = [_buttonCell image];
    if (image != nil)
        [self drawImage:image withFrame:[self imageRectForBounds:frame coordinateSpace:view]
                  inView:view];
}
@end
