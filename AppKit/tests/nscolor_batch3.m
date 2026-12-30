// SPDX-License-Identifier: MIT
// Native CMYK retention, conversion, archive, named lookup, and profile equality.
#import <AppKit/NSColor.h>
#import <AppKit/NSColorList.h>
#import <AppKit/NSColorSpace.h>

static BOOL Near(double a, double b)
{
    return a > b - 0.0001 && a < b + 0.0001;
}

int main(void)
{
    NSColorSpace *cmyk = [NSColorSpace deviceCMYKColorSpace];
    NSColorSpace *rgb = [NSColorSpace sRGBColorSpace];
    if (cmyk == nil || rgb == nil)
        return 1;
    const double inkValues[] = {0.15, 0.35, 0.55, 0.2, 0.7};
    NSColor *ink = [NSColor colorWithColorSpace:cmyk
        components:inkValues count:5];
    double values[5] = {0};
    [ink getComponents:values];
    if (ink == nil || ink.numberOfComponents != 5 ||
        !Near(values[0], 0.15) || !Near(values[1], 0.35) ||
        !Near(values[2], 0.55) || !Near(values[3], 0.2) ||
        !Near(values[4], 0.7))
        return 2;
    double c = 0, m = 0, y = 0, k = 0, a = 0;
    [ink getCyan:&c magenta:&m yellow:&y black:&k alpha:&a];
    if (!Near(c, 0.15) || !Near(m, 0.35) || !Near(y, 0.55) ||
        !Near(k, 0.2) || !Near(a, 0.7))
        return 3;
    NSColor *converted = [ink colorUsingColorSpace:rgb];
    if (converted == nil || converted.colorSpace != rgb)
        return 4;
    NSColorSpace *sameSpace = [NSColorSpace colorSpaceForColorSpaceName:
        rgb.colorSpaceName];
    if (sameSpace == nil || ![sameSpace isEqual:rgb] ||
        sameSpace.hash != rgb.hash)
        return 5;
    NSColorSpace *archived = [[NSColorSpace alloc]
        initWithICCProfileData:rgb.ICCProfileData];
    if (archived == nil || ![archived isEqual:rgb])
        return 6;
    if ([NSColorSpace _invertedDeviceGrayColorSpace] == nil ||
        [NSColorSpace _invertedGenericGrayColorSpace] == nil)
        return 7;

    NSColorList *list = [[NSColorList alloc] initWithName:
        @"NSColor batch 3 catalog"];
    NSColor *swatch = [NSColor colorWithCalibratedRed:0.12 green:0.34
        blue:0.56 alpha:1];
    [list setColor:swatch forKey:@"Batch3"];
    if ([NSColor colorWithCatalogName:list.name colorName:@"Batch3"] != swatch ||
        [NSColor colorNamed:@"Batch3"] == nil)
        return 8;
    return 0;
}
