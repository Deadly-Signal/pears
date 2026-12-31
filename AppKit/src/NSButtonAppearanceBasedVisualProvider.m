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
    NSImage *image = [_buttonCell image];
    if (image == nil)
        return NSZeroRect;
    NSSize size = image.size;
    return NSMakeRect(bounds.origin.x + (bounds.size.width - size.width) * 0.5,
                      bounds.origin.y + (bounds.size.height - size.height) * 0.5,
                      size.width, size.height);
}
- (NSRect)titleRectForBounds:(NSRect)bounds coordinateSpace:(id)space
{
    (void)space;
    return bounds;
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

    [fill setFill];
    CGContextFillRect(context, bezel);
    CGContextSetRGBStrokeColor(context, 0.38, 0.38, 0.40, 1.0);
    CGContextSetLineWidth(context, 1.0);
    CGContextStrokeRect(context, bezel);
}
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view
{
    NSImage *image = [_buttonCell image];
    if (image != nil)
        [self drawImage:image withFrame:[self imageRectForBounds:frame coordinateSpace:view]
                  inView:view];
}
@end
