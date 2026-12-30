// SPDX-License-Identifier: MIT
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char NSColorRedKey;
static char NSColorGreenKey;
static char NSColorBlueKey;
static char NSColorAlphaKey;

static double NSColorComponent(NSColor *color, const void *key)
{
    return [objc_getAssociatedObject(color, key) doubleValue];
}

static void NSColorSetComponents(NSColor *color, double red, double green,
                                 double blue, double alpha)
{
    objc_setAssociatedObject(color, &NSColorRedKey, @(red), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(color, &NSColorGreenKey, @(green), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(color, &NSColorBlueKey, @(blue), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(color, &NSColorAlphaKey, @(alpha), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static double NSColorClamp(double component)
{
    if (component < 0.0)
        return 0.0;
    if (component > 1.0)
        return 1.0;
    return component;
}

@implementation NSColor

+ (instancetype)colorWithCalibratedRed:(double)red green:(double)green
                                   blue:(double)blue alpha:(double)alpha
{
    NSColor *color = [[self alloc] init];
    if (color != nil)
        NSColorSetComponents(color, NSColorClamp(red), NSColorClamp(green),
                             NSColorClamp(blue), NSColorClamp(alpha));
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
+ (instancetype)darkGrayColor { return [self colorWithCalibratedWhite:1.0 / 3.0 alpha:1]; }
+ (instancetype)lightGrayColor { return [self colorWithCalibratedWhite:2.0 / 3.0 alpha:1]; }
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

- (double)redComponent { return NSColorComponent(self, &NSColorRedKey); }
- (double)greenComponent { return NSColorComponent(self, &NSColorGreenKey); }
- (double)blueComponent { return NSColorComponent(self, &NSColorBlueKey); }
- (double)alphaComponent { return NSColorComponent(self, &NSColorAlphaKey); }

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
        CGContextSetRGBFillColor(context, self.redComponent, self.greenComponent,
                                 self.blueComponent, self.alphaComponent);
}

- (void)setStroke
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context != NULL)
        CGContextSetRGBStrokeColor(context, self.redComponent, self.greenComponent,
                                   self.blueComponent, self.alphaComponent);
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
