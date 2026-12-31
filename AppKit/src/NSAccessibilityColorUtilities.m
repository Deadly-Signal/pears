// SPDX-License-Identifier: MIT
#import <AppKit/NSAccessibilityCustom.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSScanner.h>
#import <Foundation/NSString.h>
#import <math.h>

@implementation NSAccessibilityColorUtilities
+ (NSString *)accessibilityValueStringForRed:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForGreen:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForBlue:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForHue:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForSaturation:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForBrightness:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForAlpha:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForCyan:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForMagenta:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForYellow:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForBlack:(double)v { return [NSString stringWithFormat:@"%g", v]; }
+ (NSString *)accessibilityValueStringForGrayscale:(double)v { return [NSString stringWithFormat:@"%g", v]; }
static double PearsAccessibilityParseColorComponent(NSString *string)
{
    NSString *trimmed = [string stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (trimmed.length == 0)
        return 0.0;
    NSScanner *scanner = [NSScanner scannerWithString:trimmed];
    double value = 0.0;
    if (![scanner scanDouble:&value] || !scanner.isAtEnd || !isfinite(value))
        return 0.0;
    return value;
}
#define PEARS_ACCESSIBILITY_PARSE(name) \
+ (double)name##ValueFromAccessibilityValueString:(NSString *)string { return PearsAccessibilityParseColorComponent(string); }
PEARS_ACCESSIBILITY_PARSE(red)
PEARS_ACCESSIBILITY_PARSE(green)
PEARS_ACCESSIBILITY_PARSE(blue)
PEARS_ACCESSIBILITY_PARSE(hue)
PEARS_ACCESSIBILITY_PARSE(saturation)
PEARS_ACCESSIBILITY_PARSE(brightness)
PEARS_ACCESSIBILITY_PARSE(alpha)
PEARS_ACCESSIBILITY_PARSE(cyan)
PEARS_ACCESSIBILITY_PARSE(magenta)
PEARS_ACCESSIBILITY_PARSE(yellow)
PEARS_ACCESSIBILITY_PARSE(black)
PEARS_ACCESSIBILITY_PARSE(grayscale)
#undef PEARS_ACCESSIBILITY_PARSE
+ (NSString *)hexValueForColor:(NSColor *)color
{
    if (color == nil) return @"#000000";
    NSColor *rgb = [color colorUsingColorSpaceName:@"NSCalibratedRGBColorSpace"];
    if (rgb == nil) return @"#000000";
    double red = 0.0, green = 0.0, blue = 0.0, alpha = 0.0;
    [rgb getRed:&red green:&green blue:&blue alpha:&alpha];
    (void)alpha;
    red = isfinite(red) ? fmin(fmax(red, 0.0), 1.0) : 0.0;
    green = isfinite(green) ? fmin(fmax(green, 0.0), 1.0) : 0.0;
    blue = isfinite(blue) ? fmin(fmax(blue, 0.0), 1.0) : 0.0;
    return [NSString stringWithFormat:@"#%02X%02X%02X",
        (unsigned int)(red * 255.0 + 0.5), (unsigned int)(green * 255.0 + 0.5),
        (unsigned int)(blue * 255.0 + 0.5)];
}
@end
