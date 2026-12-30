// SPDX-License-Identifier: MIT
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGColor.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <math.h>
#import <objc/runtime.h>

static char NSColorRedKey;
static char NSColorGreenKey;
static char NSColorBlueKey;
static char NSColorAlphaKey;
static char NSColorSystemColorCacheKey;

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
    if (isnan(component))
        return 0.0;
    if (component < 0.0)
        return 0.0;
    if (component > 1.0)
        return 1.0;
    return component;
}

static NSColor *NSColorCachedSystemColor(Class colorClass, SEL selector,
                                         double red, double green,
                                         double blue, double alpha)
{
    @synchronized (colorClass) {
        NSMutableDictionary *cache = (NSMutableDictionary *)
            objc_getAssociatedObject(colorClass, &NSColorSystemColorCacheKey);
        if (cache == nil) {
            cache = [[NSMutableDictionary alloc] init];
            objc_setAssociatedObject(colorClass, &NSColorSystemColorCacheKey, cache,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        NSString *key = NSStringFromSelector(selector);
        NSColor *color = [cache objectForKey:key];
        if (color == nil) {
            color = [colorClass colorWithCalibratedRed:red green:green blue:blue alpha:alpha];
            if (color != nil)
                [cache setObject:color forKey:key];
        }
        return color;
    }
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

+ (instancetype)colorWithCalibratedHue:(double)hue saturation:(double)saturation
                            brightness:(double)brightness alpha:(double)alpha
{
    double normalizedHue = isnan(hue) ? 0.0 : fmod(hue, 1.0);
    if (normalizedHue < 0.0)
        normalizedHue += 1.0;
    double normalizedSaturation = NSColorClamp(saturation);
    double normalizedBrightness = NSColorClamp(brightness);
    double chroma = normalizedBrightness * normalizedSaturation;
    double hueSector = normalizedHue * 6.0;
    double intermediate = chroma * (1.0 - fabs(fmod(hueSector, 2.0) - 1.0));
    double red = 0.0, green = 0.0, blue = 0.0;

    if (hueSector < 1.0) {
        red = chroma;
        green = intermediate;
    } else if (hueSector < 2.0) {
        red = intermediate;
        green = chroma;
    } else if (hueSector < 3.0) {
        green = chroma;
        blue = intermediate;
    } else if (hueSector < 4.0) {
        green = intermediate;
        blue = chroma;
    } else if (hueSector < 5.0) {
        red = intermediate;
        blue = chroma;
    } else {
        red = chroma;
        blue = intermediate;
    }

    double offset = normalizedBrightness - chroma;
    return [self colorWithCalibratedRed:red + offset green:green + offset
                                   blue:blue + offset alpha:alpha];
}

+ (instancetype)blackColor { return NSColorCachedSystemColor(self, _cmd, 0, 0, 0, 1); }
+ (instancetype)whiteColor { return NSColorCachedSystemColor(self, _cmd, 1, 1, 1, 1); }
+ (instancetype)grayColor { return NSColorCachedSystemColor(self, _cmd, 0.5, 0.5, 0.5, 1); }
+ (instancetype)darkGrayColor { return NSColorCachedSystemColor(self, _cmd, 1.0 / 3.0, 1.0 / 3.0, 1.0 / 3.0, 1); }
+ (instancetype)lightGrayColor { return NSColorCachedSystemColor(self, _cmd, 2.0 / 3.0, 2.0 / 3.0, 2.0 / 3.0, 1); }
+ (instancetype)redColor
{
    return NSColorCachedSystemColor(self, _cmd, 1, 0, 0, 1);
}
+ (instancetype)greenColor
{
    return NSColorCachedSystemColor(self, _cmd, 0, 1, 0, 1);
}
+ (instancetype)blueColor
{
    return NSColorCachedSystemColor(self, _cmd, 0, 0, 1, 1);
}
+ (instancetype)clearColor { return NSColorCachedSystemColor(self, _cmd, 0, 0, 0, 0); }
+ (instancetype)controlTextColor
{
    return NSColorCachedSystemColor(self, _cmd, 0.12, 0.12, 0.12, 1.0);
}
+ (instancetype)disabledControlTextColor
{
    return NSColorCachedSystemColor(self, _cmd, 0.45, 0.45, 0.45, 1.0);
}
+ (instancetype)selectedControlColor
{
    return NSColorCachedSystemColor(self, _cmd, 0.20, 0.45, 0.90, 1.0);
}
+ (instancetype)selectedControlTextColor
{
    return NSColorCachedSystemColor(self, _cmd, 1, 1, 1, 1);
}
+ (instancetype)controlBackgroundColor
{
    return NSColorCachedSystemColor(self, _cmd, 0.94, 0.94, 0.94, 1.0);
}
+ (instancetype)windowBackgroundColor
{
    return NSColorCachedSystemColor(self, _cmd, 0.98, 0.98, 0.98, 1.0);
}
+ (instancetype)textColor
{
    return NSColorCachedSystemColor(self, _cmd, 0.12, 0.12, 0.12, 1.0);
}
+ (instancetype)textBackgroundColor
{
    return NSColorCachedSystemColor(self, _cmd, 1, 1, 1, 1);
}
+ (instancetype)contentBackgroundColor
{
    return NSColorCachedSystemColor(self, _cmd, 0.96, 0.96, 0.96, 1.0);
}

- (double)redComponent { return NSColorComponent(self, &NSColorRedKey); }
- (double)greenComponent { return NSColorComponent(self, &NSColorGreenKey); }
- (double)blueComponent { return NSColorComponent(self, &NSColorBlueKey); }
- (double)alphaComponent { return NSColorComponent(self, &NSColorAlphaKey); }

- (void)getRed:(double *)red green:(double *)green blue:(double *)blue alpha:(double *)alpha
{
    if (red != NULL) *red = self.redComponent;
    if (green != NULL) *green = self.greenComponent;
    if (blue != NULL) *blue = self.blueComponent;
    if (alpha != NULL) *alpha = self.alphaComponent;
}

- (void)getWhite:(double *)white alpha:(double *)alpha
{
    if (white != NULL)
        *white = (self.redComponent + self.greenComponent + self.blueComponent) / 3.0;
    if (alpha != NULL) *alpha = self.alphaComponent;
}

- (void)getHue:(double *)hue saturation:(double *)saturation
    brightness:(double *)brightness alpha:(double *)alpha
{
    double red = self.redComponent, green = self.greenComponent, blue = self.blueComponent;
    double maximum = fmax(red, fmax(green, blue));
    double minimum = fmin(red, fmin(green, blue));
    double delta = maximum - minimum;
    double h = 0.0;
    if (delta != 0.0) {
        if (maximum == red)
            h = fmod((green - blue) / delta, 6.0);
        else if (maximum == green)
            h = (blue - red) / delta + 2.0;
        else
            h = (red - green) / delta + 4.0;
        h /= 6.0;
        if (h < 0.0) h += 1.0;
    }
    if (hue != NULL) *hue = h;
    if (saturation != NULL) *saturation = maximum == 0.0 ? 0.0 : delta / maximum;
    if (brightness != NULL) *brightness = maximum;
    if (alpha != NULL) *alpha = self.alphaComponent;
}

- (double)hueComponent
{
    double value;
    [self getHue:&value saturation:NULL brightness:NULL alpha:NULL];
    return value;
}
- (double)saturationComponent
{
    double value;
    [self getHue:NULL saturation:&value brightness:NULL alpha:NULL];
    return value;
}
- (double)brightnessComponent
{
    double value;
    [self getHue:NULL saturation:NULL brightness:&value alpha:NULL];
    return value;
}
- (double)whiteComponent
{
    return (self.redComponent + self.greenComponent + self.blueComponent) / 3.0;
}
- (void)getComponents:(double *)components
{
    if (components != NULL)
        [self getRed:&components[0] green:&components[1] blue:&components[2] alpha:&components[3]];
}
- (long)numberOfComponents { return 4; }

- (instancetype)colorWithAlphaComponent:(double)alpha
{
    return [[self class] colorWithCalibratedRed:self.redComponent green:self.greenComponent
        blue:self.blueComponent alpha:NSColorClamp(alpha)];
}

- (instancetype)blendedColorWithFraction:(double)fraction ofColor:(NSColor *)color
{
    if (color == nil)
        return nil;
    double amount = NSColorClamp(fraction);
    return [[self class] colorWithCalibratedRed:self.redComponent * (1.0 - amount) + color.redComponent * amount
        green:self.greenComponent * (1.0 - amount) + color.greenComponent * amount
        blue:self.blueComponent * (1.0 - amount) + color.blueComponent * amount
        alpha:self.alphaComponent * (1.0 - amount) + color.alphaComponent * amount];
}

- (unsigned long)hash
{
    union { double d; unsigned long long u; } values[4];
    values[0].d = self.redComponent; values[1].d = self.greenComponent;
    values[2].d = self.blueComponent; values[3].d = self.alphaComponent;
    unsigned long result = 0;
    for (unsigned int i = 0; i < 4; i++)
        result = (result * 33UL) ^ (unsigned long)(values[i].u ^ (values[i].u >> 32));
    return result;
}

- (BOOL)isEqual:(id)object
{
    if (object == self) return YES;
    if (object == nil || ![object isKindOfClass:[NSColor class]]) return NO;
    NSColor *other = object;
    return self.redComponent == other.redComponent && self.greenComponent == other.greenComponent &&
        self.blueComponent == other.blueComponent && self.alphaComponent == other.alphaComponent;
}

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return self;
}

- (void)set { [self setFill]; }

- (void)setFill
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL)
        return;
    CGColorRef color = CGColorCreateGenericRGB(self.redComponent, self.greenComponent,
                                               self.blueComponent, self.alphaComponent);
    if (color != NULL) {
        CGContextSetFillColorWithColor(context, color);
        CGColorRelease(color);
    }
}

- (void)setStroke
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL)
        return;
    CGColorRef color = CGColorCreateGenericRGB(self.redComponent, self.greenComponent,
                                               self.blueComponent, self.alphaComponent);
    if (color != NULL) {
        CGContextSetStrokeColorWithColor(context, color);
        CGColorRelease(color);
    }
}

- (void)drawSwatchInRect:(NSRect)rect
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL || !isfinite(rect.origin.x) ||
        !isfinite(rect.origin.y) || !isfinite(rect.size.width) ||
        !isfinite(rect.size.height) || rect.size.width <= 0.0 ||
        rect.size.height <= 0.0)
        return;

    // Tahoe's inspected implementation paints white, lays down a black
    // diagonal triangle, and composites the color into that triangle. This
    // checkerboard is an intentional approximation for visibly representing
    // transparency; the exact Tahoe geometry and compositing remain TODO.
    CGContextSaveGState(context);
    CGContextClipToRect(context, rect);
    CGContextSetGrayFillColor(context, 1.0, 1.0);
    CGContextFillRect(context, rect);

    double tile = fmax(1.0, fmin(rect.size.width, rect.size.height) / 4.0);
    CGContextBeginPath(context);
    CGContextSetGrayFillColor(context, 0.82, 1.0);
    for (double y = rect.origin.y; y < rect.origin.y + rect.size.height; y += tile) {
        for (double x = rect.origin.x; x < rect.origin.x + rect.size.width; x += tile) {
            long column = (long)floor((x - rect.origin.x) / tile);
            long row = (long)floor((y - rect.origin.y) / tile);
            if (((column + row) & 1L) == 0)
                CGContextAddRect(context, CGRectMake(x, y, tile, tile));
        }
    }
    CGContextFillPath(context);

    CGColorRef color = CGColorCreateGenericRGB(self.redComponent,
        self.greenComponent, self.blueComponent, self.alphaComponent);
    if (color != NULL) {
        CGContextSetFillColorWithColor(context, color);
        CGContextFillRect(context, rect);
        CGColorRelease(color);
    }
    CGContextRestoreGState(context);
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
