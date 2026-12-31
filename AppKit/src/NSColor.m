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
#import <Foundation/NSThread.h>
#import <Foundation/NSCoder.h>
#import <AppKit/NSColorSpace.h>
#import <AppKit/NSColorList.h>
#import <AppKit/NSImage.h>
#import <math.h>
#import <objc/runtime.h>

@interface NSAppearance : NSObject
+ (NSAppearance *)currentAppearance;
+ (NSAppearance *)currentDrawingAppearance;
@property (readonly, copy) NSString *name;
@end

static char NSColorRedKey;
static char NSColorGreenKey;
static char NSColorBlueKey;
static char NSColorAlphaKey;
static char NSColorSystemColorCacheKey;
static char NSColorSpaceKey;
static char NSColorPatternKey;
static char NSColorPatternAlphaKey;
static char NSColorNativeComponentsKey;
static char NSColorDynamicNameKey;
static char NSColorDynamicProviderKey;
static char NSColorDynamicCacheKey;

static double NSColorClamp(double component);

static NSColor *NSColorResolved(NSColor *color)
{
    id provider = objc_getAssociatedObject(color, &NSColorDynamicProviderKey);
    if (provider == nil)
        return color;
    NSString *resolvingKey = [NSString stringWithFormat:
        @"org.pearos.AppKit.NSColor.resolving.%p", color];
    NSMutableDictionary *threadState = [[NSThread currentThread] threadDictionary];
    if ([threadState objectForKey:resolvingKey] != nil)
        return color;
    [threadState setObject:@YES forKey:resolvingKey];
    NSColor *resolved = nil;
    @try {
        NSAppearance *appearance = [NSAppearance currentDrawingAppearance] ?:
            [NSAppearance currentAppearance];
        NSColor * (^block)(NSAppearance *) = provider;
        id candidate = block(appearance);
        if ([candidate isKindOfClass:[NSColor class]] && candidate != color)
            resolved = candidate;
    } @finally {
        [threadState removeObjectForKey:resolvingKey];
    }
    return resolved ?: color;
}

static NSColor *NSColorDynamic(NSString *name, double lightRed,
    double lightGreen, double lightBlue, double darkRed, double darkGreen,
    double darkBlue)
{
    return [NSColor colorWithName:name dynamicProvider:^NSColor *(NSAppearance *appearance) {
        NSString *appearanceName = appearance.name;
        BOOL dark = [appearanceName containsString:@"Dark"];
        BOOL highContrast = [appearanceName containsString:@"HighContrast"];
        double factor = highContrast ? 1.0 : 0.88;
        return [NSColor colorWithCalibratedRed:dark ? darkRed : lightRed
            green:dark ? darkGreen : lightGreen
            blue:dark ? darkBlue : lightBlue alpha:factor];
    }];
}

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
    NSDictionary *systemColors = @{
        @"labelColor": self.labelColor, @"secondaryLabelColor": self.secondaryLabelColor,
        @"tertiaryLabelColor": self.tertiaryLabelColor,
        @"quaternaryLabelColor": self.quaternaryLabelColor,
        @"placeholderTextColor": self.placeholderTextColor,
        @"separatorColor": self.separatorColor, @"linkColor": self.linkColor,
        @"controlAccentColor": self.controlAccentColor,
        @"systemBlueColor": self.systemBlueColor, @"systemRedColor": self.systemRedColor,
        @"systemOrangeColor": self.systemOrangeColor, @"systemYellowColor": self.systemYellowColor,
        @"systemGreenColor": self.systemGreenColor, @"systemMintColor": self.systemMintColor,
        @"systemTealColor": self.systemTealColor, @"systemCyanColor": self.systemCyanColor,
        @"systemIndigoColor": self.systemIndigoColor, @"systemPurpleColor": self.systemPurpleColor,
        @"systemPinkColor": self.systemPinkColor, @"systemBrownColor": self.systemBrownColor,
        @"systemGrayColor": self.systemGrayColor, @"systemFillColor": self.systemFillColor
        , @"controlTextColor": self.controlTextColor,
        @"disabledControlTextColor": self.disabledControlTextColor,
        @"selectedControlColor": self.selectedControlColor,
        @"selectedControlTextColor": self.selectedControlTextColor,
        @"controlBackgroundColor": self.controlBackgroundColor,
        @"windowBackgroundColor": self.windowBackgroundColor,
        @"textColor": self.textColor, @"textBackgroundColor": self.textBackgroundColor,
        @"contentBackgroundColor": self.contentBackgroundColor,
        @"selectedContentBackgroundColor": self.selectedContentBackgroundColor,
        @"unemphasizedSelectedContentBackgroundColor":
            self.unemphasizedSelectedContentBackgroundColor,
        @"secondarySystemFillColor": self.secondarySystemFillColor,
        @"tertiarySystemFillColor": self.tertiarySystemFillColor,
        @"quaternarySystemFillColor": self.quaternarySystemFillColor,
        @"quinarySystemFillColor": self.quinarySystemFillColor
    };
    NSColor *system = [systemColors objectForKey:name];
    if (system != nil)
        return system;
    for (NSColorList *list in [NSColorList availableColorLists]) {
        NSColor *color = [list colorWithKey:name];
        if (color != nil)
            return color;
    }
    return nil;
}

+ (instancetype)colorNamed:(id)name bundle:(id)bundle
{
    (void)bundle;
    // TODO: Resolve bundle-local .clr and Assets.car catalogs when CoreUI is available.
    return [self colorNamed:name];
}

+ (instancetype)colorWithName:(id)name dynamicProvider:(id)provider
{
    if (![name isKindOfClass:[NSString class]] ||
        ![provider isKindOfClass:NSClassFromString(@"NSBlock")])
        return nil;
    @synchronized (self) {
        NSMutableDictionary *cache = objc_getAssociatedObject(self,
            &NSColorDynamicCacheKey);
        if (cache == nil) {
            cache = [NSMutableDictionary dictionary];
            objc_setAssociatedObject(self, &NSColorDynamicCacheKey, cache,
                OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        NSColor *color = [cache objectForKey:name];
        if (color != nil)
            return color;
        color = [[self alloc] init];
        if (color == nil)
            return nil;
        objc_setAssociatedObject(color, &NSColorDynamicNameKey, name,
            OBJC_ASSOCIATION_COPY_NONATOMIC);
        objc_setAssociatedObject(color, &NSColorDynamicProviderKey, provider,
            OBJC_ASSOCIATION_COPY_NONATOMIC);
        [cache setObject:color forKey:name];
        return color;
    }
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
    return NSColorDynamic(@"controlTextColor", .12,.12,.12, .92,.92,.92);
}
+ (instancetype)disabledControlTextColor
{
    return NSColorDynamic(@"disabledControlTextColor", .45,.45,.45, .50,.50,.52);
}
+ (instancetype)selectedControlColor
{
    return NSColorDynamic(@"selectedControlColor", .20,.45,.90, .20,.45,.90);
}
+ (instancetype)selectedControlTextColor
{
    return NSColorDynamic(@"selectedControlTextColor", 1,1,1, 1,1,1);
}
+ (instancetype)controlBackgroundColor
{
    return NSColorDynamic(@"controlBackgroundColor", .94,.94,.94, .16,.16,.18);
}
+ (instancetype)windowBackgroundColor
{
    return NSColorDynamic(@"windowBackgroundColor", .98,.98,.98, .12,.12,.14);
}
+ (instancetype)textColor
{
    return NSColorDynamic(@"textColor", .12,.12,.12, .92,.92,.92);
}
+ (instancetype)textBackgroundColor
{
    return NSColorDynamic(@"textBackgroundColor", 1,1,1, .12,.12,.14);
}
+ (instancetype)contentBackgroundColor
{
    return NSColorDynamic(@"contentBackgroundColor", .96,.96,.96, .10,.10,.12);
}

#define NSCOLOR_DYNAMIC_FACTORY(method, name, lr, lg, lb, dr, dg, db) \
+ (instancetype)method { return NSColorDynamic(@#name, lr, lg, lb, dr, dg, db); }
NSCOLOR_DYNAMIC_FACTORY(labelColor, labelColor, .12,.12,.12, .92,.92,.92)
NSCOLOR_DYNAMIC_FACTORY(secondaryLabelColor, secondaryLabelColor, .35,.35,.37, .68,.68,.70)
NSCOLOR_DYNAMIC_FACTORY(tertiaryLabelColor, tertiaryLabelColor, .52,.52,.54, .50,.50,.52)
NSCOLOR_DYNAMIC_FACTORY(quaternaryLabelColor, quaternaryLabelColor, .68,.68,.70, .36,.36,.38)
NSCOLOR_DYNAMIC_FACTORY(placeholderTextColor, placeholderTextColor, .55,.55,.57, .48,.48,.50)
NSCOLOR_DYNAMIC_FACTORY(separatorColor, separatorColor, .78,.78,.80, .36,.36,.38)
NSCOLOR_DYNAMIC_FACTORY(selectedContentBackgroundColor, selectedContentBackgroundColor, .20,.45,.90, .20,.45,.90)
NSCOLOR_DYNAMIC_FACTORY(unemphasizedSelectedContentBackgroundColor, unemphasizedSelectedContentBackgroundColor, .82,.82,.84, .35,.35,.38)
NSCOLOR_DYNAMIC_FACTORY(linkColor, linkColor, .00,.30,.90, .35,.58,1.0)
NSCOLOR_DYNAMIC_FACTORY(controlAccentColor, controlAccentColor, .20,.45,.90, .30,.55,.98)
NSCOLOR_DYNAMIC_FACTORY(systemBlueColor, systemBlueColor, .00,.48,.98, .04,.52,1.0)
NSCOLOR_DYNAMIC_FACTORY(systemRedColor, systemRedColor, .90,.20,.20, 1.0,.28,.28)
NSCOLOR_DYNAMIC_FACTORY(systemOrangeColor, systemOrangeColor, 1.0,.48,.00, 1.0,.58,.10)
NSCOLOR_DYNAMIC_FACTORY(systemYellowColor, systemYellowColor, 1.0,.80,.00, 1.0,.84,.10)
NSCOLOR_DYNAMIC_FACTORY(systemGreenColor, systemGreenColor, .20,.68,.30, .25,.75,.35)
NSCOLOR_DYNAMIC_FACTORY(systemMintColor, systemMintColor, .00,.72,.62, .20,.82,.72)
NSCOLOR_DYNAMIC_FACTORY(systemTealColor, systemTealColor, .20,.65,.70, .28,.75,.80)
NSCOLOR_DYNAMIC_FACTORY(systemCyanColor, systemCyanColor, .20,.68,.82, .25,.75,.90)
NSCOLOR_DYNAMIC_FACTORY(systemIndigoColor, systemIndigoColor, .35,.35,.85, .45,.45,.95)
NSCOLOR_DYNAMIC_FACTORY(systemPurpleColor, systemPurpleColor, .62,.30,.80, .72,.40,.90)
NSCOLOR_DYNAMIC_FACTORY(systemPinkColor, systemPinkColor, .95,.30,.55, 1.0,.40,.65)
NSCOLOR_DYNAMIC_FACTORY(systemBrownColor, systemBrownColor, .60,.42,.30, .68,.50,.38)
NSCOLOR_DYNAMIC_FACTORY(systemGrayColor, systemGrayColor, .56,.56,.58, .65,.65,.67)
NSCOLOR_DYNAMIC_FACTORY(systemFillColor, systemFillColor, .47,.47,.50, .30,.30,.33)
NSCOLOR_DYNAMIC_FACTORY(secondarySystemFillColor, secondarySystemFillColor, .38,.38,.40, .26,.26,.29)
NSCOLOR_DYNAMIC_FACTORY(tertiarySystemFillColor, tertiarySystemFillColor, .28,.28,.30, .20,.20,.23)
NSCOLOR_DYNAMIC_FACTORY(quaternarySystemFillColor, quaternarySystemFillColor, .18,.18,.20, .14,.14,.17)
NSCOLOR_DYNAMIC_FACTORY(quinarySystemFillColor, quinarySystemFillColor, .12,.12,.14, .10,.10,.12)
NSCOLOR_DYNAMIC_FACTORY(gridColor, gridColor, .75,.75,.77, .35,.35,.37)
NSCOLOR_DYNAMIC_FACTORY(headerTextColor, headerTextColor, .20,.20,.22, .85,.85,.87)
+ (NSArray *)alternatingContentBackgroundColors
{
    return [NSArray arrayWithObjects:
        [self colorWithCalibratedWhite:.96 alpha:1],
        [self colorWithCalibratedWhite:.92 alpha:1], nil];
}
#undef NSCOLOR_DYNAMIC_FACTORY

- (double)redComponent { NSColor *r=NSColorResolved(self); return r==self ? NSColorComponent(self,&NSColorRedKey) : r.redComponent; }
- (double)greenComponent { NSColor *r=NSColorResolved(self); return r==self ? NSColorComponent(self,&NSColorGreenKey) : r.greenComponent; }
- (double)blueComponent { NSColor *r=NSColorResolved(self); return r==self ? NSColorComponent(self,&NSColorBlueKey) : r.blueComponent; }
- (double)alphaComponent { NSColor *r=NSColorResolved(self); return r==self ? NSColorComponent(self,&NSColorAlphaKey) : r.alphaComponent; }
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
    NSString *dynamicName = objc_getAssociatedObject(self, &NSColorDynamicNameKey);
    if (dynamicName != nil) {
        [coder encodeObject:dynamicName forKey:@"dynamicName"];
        return;
    }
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
    NSString *dynamicName = [coder decodeObjectOfClass:[NSString class]
        forKey:@"dynamicName"];
    if (dynamicName != nil) {
        NSColor *named = [[self class] colorNamed:dynamicName];
        if (named != nil)
            return named;
    }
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
    NSString *dynamicName = objc_getAssociatedObject(self, &NSColorDynamicNameKey);
    if (dynamicName != nil)
        return dynamicName.hash;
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
    NSString *dynamicName = objc_getAssociatedObject(self, &NSColorDynamicNameKey);
    NSString *otherName = objc_getAssociatedObject(other, &NSColorDynamicNameKey);
    if (dynamicName != nil || otherName != nil)
        return dynamicName != nil && [dynamicName isEqual:otherName];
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
