// SPDX-License-Identifier: MIT
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>

static double NSColorClamp(double component)
{
    if (component < 0.0)
        return 0.0;
    if (component > 1.0)
        return 1.0;
    return component;
}

@implementation NSColor {
    double _red;
    double _green;
    double _blue;
    double _alpha;
}

+ (instancetype)colorWithCalibratedRed:(double)red green:(double)green
                                   blue:(double)blue alpha:(double)alpha
{
    NSColor *color = [[self alloc] init];
    if (color != nil) {
        color->_red = NSColorClamp(red);
        color->_green = NSColorClamp(green);
        color->_blue = NSColorClamp(blue);
        color->_alpha = NSColorClamp(alpha);
    }
    return color;
}

+ (instancetype)colorWithCalibratedWhite:(double)white alpha:(double)alpha
{
    double component = NSColorClamp(white);
    return [self colorWithCalibratedRed:component green:component
                                   blue:component alpha:alpha];
}

+ (instancetype)blackColor { return [self colorWithCalibratedWhite:0 alpha:1]; }
+ (instancetype)whiteColor { return [self colorWithCalibratedWhite:1 alpha:1]; }
+ (instancetype)grayColor { return [self colorWithCalibratedWhite:0.5 alpha:1]; }
+ (instancetype)redColor
{
    return [self colorWithCalibratedRed:1 green:0 blue:0 alpha:1];
}
+ (instancetype)greenColor
{
    return [self colorWithCalibratedRed:0 green:1 blue:0 alpha:1];
}
+ (instancetype)blueColor
{
    return [self colorWithCalibratedRed:0 green:0 blue:1 alpha:1];
}
+ (instancetype)clearColor { return [self colorWithCalibratedWhite:0 alpha:0]; }
+ (instancetype)controlTextColor
{
    return [self colorWithCalibratedWhite:0.12 alpha:1.0];
}
+ (instancetype)disabledControlTextColor
{
    return [self colorWithCalibratedWhite:0.45 alpha:1.0];
}
+ (instancetype)selectedControlColor
{
    return [self colorWithCalibratedRed:0.20 green:0.45 blue:0.90 alpha:1.0];
}
+ (instancetype)selectedControlTextColor
{
    return [self whiteColor];
}
+ (instancetype)controlBackgroundColor
{
    return [self colorWithCalibratedWhite:0.94 alpha:1.0];
}
+ (instancetype)windowBackgroundColor
{
    return [self colorWithCalibratedWhite:0.98 alpha:1.0];
}
+ (instancetype)textColor
{
    return [self controlTextColor];
}
+ (instancetype)textBackgroundColor
{
    return [self whiteColor];
}
+ (instancetype)contentBackgroundColor
{
    return [self colorWithCalibratedWhite:0.96 alpha:1.0];
}

- (double)redComponent { return _red; }
- (double)greenComponent { return _green; }
- (double)blueComponent { return _blue; }
- (double)alphaComponent { return _alpha; }

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return self;
}

- (void)set { [self setFill]; }

- (void)setFill
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context != NULL)
        CGContextSetRGBFillColor(context, _red, _green, _blue, _alpha);
}

- (void)setStroke
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context != NULL)
        CGContextSetRGBStrokeColor(context, _red, _green, _blue, _alpha);
}
@end

void NSRectFill(NSRect rect)
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context != NULL)
        CGContextFillRect(context, rect);
}

void NSFrameRect(NSRect rect)
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context != NULL)
        CGContextStrokeRect(context, rect);
}
