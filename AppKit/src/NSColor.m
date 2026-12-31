// SPDX-License-Identifier: MIT
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGColor.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGPattern.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSString.h>
#import <Foundation/NSCoder.h>
#import <AppKit/NSColorSpace.h>
#import <AppKit/NSColorList.h>
#import <AppKit/NSImage.h>
#import <math.h>
#import <objc/runtime.h>

static char NSColorRedKey;
static char NSColorGreenKey;
static char NSColorBlueKey;
static char NSColorAlphaKey;
static char NSColorSystemColorCacheKey;
static char NSColorSpaceKey;
static char NSColorPatternKey;
static char NSColorPatternAlphaKey;
static char NSColorNativeComponentsKey;

static double NSColorClamp(double component);

static void NSColorPatternDraw(void *info, CGContextRef context)
{
    NSImage *image = (__bridge NSImage *)info;
    NSSize size = image.size;
    if (image == nil || !isfinite(size.width) || !isfinite(size.height) ||
        size.width <= 0.0 || size.height <= 0.0)
        return;
    NSGraphicsContext *graphicsContext =
        [NSGraphicsContext graphicsContextWithCGContext:context flipped:NO];
    if (graphicsContext == nil)
        return;
    [NSGraphicsContext _pushGraphicsContext:graphicsContext];
    [image drawInRect:NSMakeRect(0, 0, size.width, size.height)
             fromRect:NSZeroRect operation:2 fraction:1.0];
    [NSGraphicsContext _popGraphicsContext];
}

static void NSColorPatternRelease(void *info)
{
    (void)CFBridgingRelease(info);
}

static CGColorRef NSColorCreatePatternColor(NSImage *image, CGFloat alpha)
{
    if (image == nil || !isfinite(alpha))
        return NULL;
    NSSize size = image.size;
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width <= 0.0 || size.height <= 0.0)
        return NULL;
    CGPatternCallbacks callbacks = { 0, NSColorPatternDraw,
                                     NSColorPatternRelease };
    void *retainedImage = (__bridge_retained void *)image;
    CGPatternRef pattern = CGPatternCreate(retainedImage,
        CGRectMake(0, 0, size.width, size.height),
        CGAffineTransformIdentity, size.width, size.height,
        kCGPatternTilingConstantSpacing, true, &callbacks);
    if (pattern == NULL) {
        (void)CFBridgingRelease(retainedImage);
        return NULL;
    }
    CGColorSpaceRef patternSpace = CGColorSpaceCreatePattern(NULL);
    if (patternSpace == NULL) {
        CGPatternRelease(pattern);
        return NULL;
    }
    alpha = NSColorClamp(alpha);
    CGColorRef color = CGColorCreateWithPattern(patternSpace, pattern, &alpha);
    CGColorSpaceRelease(patternSpace);
    CGPatternRelease(pattern);
    return color;
}

static double NSColorComponent(NSColor *color, const void *key)
{
    if (key == &NSColorAlphaKey &&
        objc_getAssociatedObject(color, &NSColorPatternKey) != nil) {
        NSNumber *alpha = objc_getAssociatedObject(color, &NSColorPatternAlphaKey);
        return alpha == nil ? 1.0 : alpha.doubleValue;
    }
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

static double NSColorNormalizeForSpace(double component, NSColorSpace *space)
{
    if (!isfinite(component))
        return 0.0;
    return space.allowsExtendedRange ? component : NSColorClamp(component);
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

+ (BOOL)supportsSecureCoding { return YES; }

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

+ (instancetype)colorWithDeviceRed:(double)red green:(double)green blue:(double)blue alpha:(double)alpha
{
    const double components[] = { red, green, blue, alpha };
    return [self colorWithColorSpace:[NSColorSpace deviceRGBColorSpace]
                          components:components count:4];
}
+ (instancetype)colorWithDeviceWhite:(double)white alpha:(double)alpha
{
    const double components[] = { white, alpha };
    return [self colorWithColorSpace:[NSColorSpace deviceGrayColorSpace]
                          components:components count:2];
}
+ (instancetype)colorWithDeviceHue:(double)hue saturation:(double)saturation brightness:(double)brightness alpha:(double)alpha
{
    return [self colorWithCalibratedHue:hue saturation:saturation brightness:brightness alpha:alpha];
}
+ (instancetype)colorWithDeviceCyan:(double)cyan magenta:(double)magenta yellow:(double)yellow black:(double)black alpha:(double)alpha
{
    const double components[] = {cyan, magenta, yellow, black, alpha};
    return [self colorWithColorSpace:[NSColorSpace deviceCMYKColorSpace]
                          components:components count:5];
}
+ (instancetype)colorWithColorSpace:(NSColorSpace *)space components:(const double *)components count:(long)count
{
    if (space == nil || components == NULL || count < 1 ||
        count > space.numberOfColorComponents + 1 || count > 16)
        return nil;
    long expected = (long)space.numberOfColorComponents + 1;
    if (count != expected)
        return nil;
    // Preserve native-space components; converting to RGB here loses CMYK,
    // Lab, and profile-defined values before a later ColorSync transform.
    NSColor *color = [[self alloc] init];
    if (color == nil)
        return nil;
    double alpha = NSColorClamp(components[count - 1]);
    double red = 0.0, green = 0.0, blue = 0.0;
    switch (space.colorSpaceModel) {
    case NSColorSpaceModelGray:
        red = green = blue = NSColorNormalizeForSpace(components[0], space);
        break;
    case NSColorSpaceModelRGB:
        red = NSColorNormalizeForSpace(components[0], space);
        green = NSColorNormalizeForSpace(components[1], space);
        blue = NSColorNormalizeForSpace(components[2], space);
        break;
    default: {
        /*
         * Preserve native components below, but derive scalar RGB accessors
         * through CoreGraphics so CMYK, Lab, and profile-defined spaces use
         * their actual ColorSync transform instead of an approximate formula.
         */
        double nativeValues[16];
        if (count > (long)(sizeof(nativeValues) / sizeof(nativeValues[0])))
            return nil;
        for (long index = 0; index < count; index++)
            nativeValues[index] = components[index];
        CGColorRef nativeColor = CGColorCreate(space.CGColorSpace, nativeValues);
        NSColorSpace *rgbSpace = [NSColorSpace genericRGBColorSpace];
        CGColorRef rgbColor = nativeColor == NULL || rgbSpace == nil ? NULL :
            [rgbSpace _newCGColorByConvertingCGColor:nativeColor];
        if (nativeColor != NULL)
            CGColorRelease(nativeColor);
        if (rgbColor == NULL) {
            if (space.colorSpaceModel != NSColorSpaceModelCMYK)
                return nil;
            double c = NSColorNormalizeForSpace(components[0], space);
            double m = NSColorNormalizeForSpace(components[1], space);
            double y = NSColorNormalizeForSpace(components[2], space);
            double k = NSColorNormalizeForSpace(components[3], space);
            red = (1.0 - c) * (1.0 - k);
            green = (1.0 - m) * (1.0 - k);
            blue = (1.0 - y) * (1.0 - k);
            break;
        }
        const CGFloat *rgbComponents = CGColorGetComponents(rgbColor);
        size_t rgbCount = CGColorGetNumberOfComponents(rgbColor);
        if (rgbComponents == NULL || rgbCount != 4) {
            CGColorRelease(rgbColor);
            return nil;
        }
        red = rgbComponents[0];
        green = rgbComponents[1];
        blue = rgbComponents[2];
        alpha = rgbComponents[3];
        CGColorRelease(rgbColor);
        break;
    }
    }
    NSColorSetComponents(color, red, green, blue, alpha);
    objc_setAssociatedObject(color, &NSColorSpaceKey, space,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSMutableArray *native = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
    for (long index = 0; index < count; index++)
        [native addObject:@(index == count - 1 ? alpha :
            NSColorNormalizeForSpace(components[index], space))];
    objc_setAssociatedObject(color, &NSColorNativeComponentsKey, native,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return color;
}
+ (instancetype)colorWithPatternImage:(NSImage *)image
{
    if (image == nil) return nil;
    NSColor *color = [[self alloc] init];
    objc_setAssociatedObject(color, &NSColorPatternKey, image, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(color, &NSColorPatternAlphaKey, @1.0,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CGColorSpaceRef patternSpace = CGColorSpaceCreatePattern(NULL);
    if (patternSpace != NULL) {
        NSColorSpace *space = [NSColorSpace colorSpaceForCGColorSpace:patternSpace];
        if (space != nil)
            objc_setAssociatedObject(color, &NSColorSpaceKey, space,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        CGColorSpaceRelease(patternSpace);
    }
    return color;
}
+ (instancetype)colorWithCatalogName:(id)catalogName colorName:(id)colorName
{
    if (![catalogName isKindOfClass:[NSString class]] ||
        ![colorName isKindOfClass:[NSString class]])
        return nil;
    NSColorList *list = [NSColorList colorListNamed:catalogName];
    NSColor *color = [list colorWithKey:colorName];
    if (color != nil)
        return color;
    return nil;
}
+ (instancetype)colorNamed:(id)name
{
    if (![name isKindOfClass:[NSString class]])
        return nil;
    for (NSColorList *list in [NSColorList availableColorLists]) {
        NSColor *color = [list colorWithKey:name];
        if (color != nil)
            return color;
    }
    return nil;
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
- (NSImage *)patternImage { return objc_getAssociatedObject(self, &NSColorPatternKey); }
- (NSColorSpace *)colorSpace
{
    NSColorSpace *space = objc_getAssociatedObject(self, &NSColorSpaceKey);
    return space ?: [NSColorSpace genericRGBColorSpace];
}
- (double)cyanComponent { return 1.0 - self.redComponent; }
- (double)magentaComponent { return 1.0 - self.greenComponent; }
- (double)yellowComponent { return 1.0 - self.blueComponent; }
- (double)blackComponent
{
    double minimum = fmin(self.redComponent, fmin(self.greenComponent, self.blueComponent));
    return 1.0 - minimum;
}
- (void)getCyan:(double *)cyan magenta:(double *)magenta yellow:(double *)yellow black:(double *)black alpha:(double *)alpha
{
    NSArray *native = objc_getAssociatedObject(self, &NSColorNativeComponentsKey);
    if (self.colorSpace.colorSpaceModel == NSColorSpaceModelCMYK &&
        native.count == 5) {
        if (cyan) *cyan = [native[0] doubleValue];
        if (magenta) *magenta = [native[1] doubleValue];
        if (yellow) *yellow = [native[2] doubleValue];
        if (black) *black = [native[3] doubleValue];
        if (alpha) *alpha = [native[4] doubleValue];
        return;
    }
    double minimum = fmin(self.redComponent,
                          fmin(self.greenComponent, self.blueComponent));
    double k = 1.0 - minimum;
    double denominator = 1.0 - k;
    if (denominator <= 0.0)
        denominator = 1.0;
    if (cyan) *cyan = k >= 1.0 ? 0.0 : (1.0 - self.redComponent - k) / denominator;
    if (magenta) *magenta = k >= 1.0 ? 0.0 : (1.0 - self.greenComponent - k) / denominator;
    if (yellow) *yellow = k >= 1.0 ? 0.0 : (1.0 - self.blueComponent - k) / denominator;
    if (black) *black = k;
    if (alpha) *alpha = self.alphaComponent;
}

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
    if (components == NULL)
        return;
    NSArray *native = objc_getAssociatedObject(self, &NSColorNativeComponentsKey);
    if (native != nil) {
        for (NSUInteger index = 0; index < native.count; index++)
            components[index] = [native[index] doubleValue];
    } else {
        [self getRed:&components[0] green:&components[1] blue:&components[2] alpha:&components[3]];
    }
}
- (long)numberOfComponents
{
    NSArray *native = objc_getAssociatedObject(self, &NSColorNativeComponentsKey);
    return native == nil ? 4 : (long)native.count;
}

- (instancetype)colorWithAlphaComponent:(double)alpha
{
    if (self.patternImage != nil) {
        NSColor *copy = [[self class] colorWithPatternImage:self.patternImage];
        if (copy != nil)
            objc_setAssociatedObject(copy, &NSColorPatternAlphaKey,
                @(NSColorClamp(alpha)), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return copy;
    }
    NSArray *native = objc_getAssociatedObject(self, &NSColorNativeComponentsKey);
    NSColorSpace *space = self.colorSpace;
    if (native != nil && native.count > 0) {
        NSUInteger count = native.count;
        double components[16];
        if (count > sizeof(components) / sizeof(components[0]))
            return nil;
        for (NSUInteger index = 0; index < count; index++)
            components[index] = [native[index] doubleValue];
        components[count - 1] = NSColorClamp(alpha);
        return [[self class] colorWithColorSpace:space components:components
                                           count:(long)count];
    }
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

- (instancetype)colorUsingColorSpace:(NSColorSpace *)space
{
    if (space == nil)
        return nil;
    if (self.patternImage != nil) {
        // A pattern has no scalar ICC components to transform. Preserve its
        // pattern identity when callers request the pattern model itself.
        return space.colorSpaceModel == NSColorSpaceModelPattern ? self : nil;
    }
    NSColorSpace *sourceSpace = self.colorSpace;
    if ([sourceSpace isEqual:space])
        return self;
    NSArray *native = objc_getAssociatedObject(self, &NSColorNativeComponentsKey);
    double sourceValues[16];
    size_t sourceCount = 4;
    if (native != nil && native.count <= 16) {
        sourceCount = native.count;
        for (size_t i = 0; i < sourceCount; i++)
            sourceValues[i] = [native[i] doubleValue];
    } else {
        sourceValues[0] = self.redComponent;
        sourceValues[1] = self.greenComponent;
        sourceValues[2] = self.blueComponent;
        sourceValues[3] = self.alphaComponent;
    }
    CGColorRef source = CGColorCreate(sourceSpace.CGColorSpace, sourceValues);
    CGColorRef result = source == NULL ? NULL :
        [space _newCGColorByConvertingCGColor:source];
    if (source != NULL)
        CGColorRelease(source);
    if (result == NULL)
        return nil;
    size_t count = CGColorGetNumberOfComponents(result);
    const CGFloat *values = CGColorGetComponents(result);
    if (values == NULL || count != (size_t)space.numberOfColorComponents + 1) {
        CGColorRelease(result);
        return nil;
    }
    double components[16];
    if (count > sizeof(components) / sizeof(components[0])) {
        CGColorRelease(result);
        return nil;
    }
    for (size_t i = 0; i < count; i++)
        components[i] = i + 1 == count ? NSColorClamp(values[i]) :
            NSColorNormalizeForSpace(values[i], space);
    NSColor *converted = [[self class] colorWithColorSpace:space
        components:components count:(long)count];
    CGColorRelease(result);
    return converted;
}
- (instancetype)colorUsingColorSpaceName:(id)name
{
    NSColorSpace *space = [NSColorSpace colorSpaceForColorSpaceName:name];
    return space == nil ? nil : [self colorUsingColorSpace:space];
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    if (self.patternImage != nil) {
        [coder encodeObject:self.patternImage forKey:@"patternImage"];
        [coder encodeDouble:self.alphaComponent forKey:@"patternAlpha"];
        return;
    }
    NSArray *native = objc_getAssociatedObject(self, &NSColorNativeComponentsKey);
    if (native != nil)
        [coder encodeObject:native forKey:@"nativeComponents"];
    [coder encodeDouble:self.redComponent forKey:@"red"];
    [coder encodeDouble:self.greenComponent forKey:@"green"];
    [coder encodeDouble:self.blueComponent forKey:@"blue"];
    [coder encodeDouble:self.alphaComponent forKey:@"alpha"];
    [coder encodeObject:self.colorSpace forKey:@"colorSpace"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSImage *pattern = [coder decodeObjectOfClass:[NSImage class]
                                            forKey:@"patternImage"];
    if (pattern != nil) {
        NSColor *color = [[self class] colorWithPatternImage:pattern];
        double alpha = [coder containsValueForKey:@"patternAlpha"]
            ? [coder decodeDoubleForKey:@"patternAlpha"] : 1.0;
        if (!isfinite(alpha))
            return nil;
        if (color != nil)
            objc_setAssociatedObject(color, &NSColorPatternAlphaKey,
                @(NSColorClamp(alpha)), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return color;
    }
    NSSet *allowedClasses = [NSSet setWithObjects:[NSArray class],
        [NSNumber class], nil];
    NSArray *native = [coder decodeObjectOfClasses:allowedClasses
                                           forKey:@"nativeComponents"];
    NSColorSpace *space = [coder decodeObjectOfClass:[NSColorSpace class]
                                               forKey:@"colorSpace"];
    if (native != nil && space != nil &&
        native.count == (NSUInteger)space.numberOfColorComponents + 1 &&
        native.count <= 16) {
        double components[16];
        BOOL valid = YES;
        for (NSUInteger index = 0; index < native.count; index++) {
            components[index] = [native[index] doubleValue];
            if (!isfinite(components[index]))
                valid = NO;
        }
        if (valid) {
            NSColor *color = [[self class] colorWithColorSpace:space
                components:components count:(long)native.count];
            if (color != nil)
                return color;
        }
    }
    double red = [coder decodeDoubleForKey:@"red"];
    double green = [coder decodeDoubleForKey:@"green"];
    double blue = [coder decodeDoubleForKey:@"blue"];
    double alpha = [coder decodeDoubleForKey:@"alpha"];
    if (!isfinite(red) || !isfinite(green) || !isfinite(blue) ||
        !isfinite(alpha))
        return nil;
    self = [self init];
    if (self != nil) {
        NSColorSetComponents(self, NSColorClamp(red), NSColorClamp(green),
            NSColorClamp(blue), NSColorClamp(alpha));
        if (space != nil) objc_setAssociatedObject(self, &NSColorSpaceKey, space, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}

- (unsigned long)hash
{
    if (self.patternImage != nil)
        return (unsigned long)(__bridge void *)self.patternImage ^
            (unsigned long)(self.alphaComponent * 65535.0);
    double values[4] = {self.redComponent, self.greenComponent, self.blueComponent, self.alphaComponent};
    unsigned long result = 0;
    for (unsigned int i = 0; i < 4; i++)
        result = (result * 33UL) ^ (unsigned long)(values[i] * 65535.0);
    return result;
}

- (BOOL)isEqual:(id)object
{
    if (object == self) return YES;
    if (object == nil || ![object isKindOfClass:[NSColor class]]) return NO;
    NSColor *other = object;
    if (self.patternImage != nil || other.patternImage != nil)
        return self.patternImage != nil && self.patternImage == other.patternImage &&
            self.alphaComponent == other.alphaComponent;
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
    NSImage *patternImage = self.patternImage;
    if (patternImage != nil) {
        CGColorRef patternColor = NSColorCreatePatternColor(patternImage,
                                                             self.alphaComponent);
        if (patternColor != NULL) {
            CGContextSetFillColorWithColor(context, patternColor);
            CGColorRelease(patternColor);
        }
        return;
    }
    NSArray *native = objc_getAssociatedObject(self, &NSColorNativeComponentsKey);
    double components[16];
    size_t componentCount = 4;
    if (native != nil && native.count <= 16) {
        componentCount = native.count;
        for (size_t index = 0; index < componentCount; index++)
            components[index] = [native[index] doubleValue];
    } else {
        components[0] = self.redComponent;
        components[1] = self.greenComponent;
        components[2] = self.blueComponent;
        components[3] = self.alphaComponent;
    }
    CGColorRef color = CGColorCreate(self.colorSpace.CGColorSpace, components);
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
    if (self.patternImage != nil) {
        CGColorRef patternColor = NSColorCreatePatternColor(self.patternImage,
                                                             self.alphaComponent);
        if (patternColor != NULL) {
            CGContextSetStrokeColorWithColor(context, patternColor);
            CGColorRelease(patternColor);
        }
        return;
    }
    NSArray *native = objc_getAssociatedObject(self, &NSColorNativeComponentsKey);
    double components[16];
    size_t componentCount = 4;
    if (native != nil && native.count <= 16) {
        componentCount = native.count;
        for (size_t index = 0; index < componentCount; index++)
            components[index] = [native[index] doubleValue];
    } else {
        components[0] = self.redComponent;
        components[1] = self.greenComponent;
        components[2] = self.blueComponent;
        components[3] = self.alphaComponent;
    }
    CGColorRef color = CGColorCreate(self.colorSpace.CGColorSpace, components);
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

    CGContextSaveGState(context);
    CGContextClipToRect(context, rect);
    CGContextSetGrayFillColor(context, 1.0, 1.0);
    CGContextFillRect(context, rect);
    CGContextMoveToPoint(context, rect.origin.x, rect.origin.y);
    CGContextAddLineToPoint(context, rect.origin.x + rect.size.width,
                            rect.origin.y + rect.size.height);
    CGContextAddLineToPoint(context, rect.origin.x, rect.origin.y + rect.size.height);
    CGContextClosePath(context);
    CGContextClip(context);
    if (self.patternImage != nil) {
        NSSize tileSize = self.patternImage.size;
        if (isfinite(tileSize.width) && isfinite(tileSize.height) &&
            tileSize.width > 0.0 && tileSize.height > 0.0)
            [self.patternImage drawInRect:rect fromRect:NSZeroRect operation:2 fraction:1.0];
    } else {
        CGColorRef color = CGColorCreateGenericRGB(self.redComponent,
            self.greenComponent, self.blueComponent, self.alphaComponent);
        if (color != NULL) {
            CGContextSetFillColorWithColor(context, color);
            CGContextFillRect(context, rect);
            CGColorRelease(color);
        }
    }
    CGContextRestoreGState(context);
}
@end
