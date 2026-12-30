// SPDX-License-Identifier: MIT
// Batch validation for profiled colors, native components, and catalog lookup.
#import <AppKit/NSColor.h>
#import <AppKit/NSColorList.h>
#import <AppKit/NSColorSpace.h>

int main(void)
{
    NSColorSpace *rgb = [NSColorSpace sRGBColorSpace];
    NSColorSpace *cmyk = [NSColorSpace deviceCMYKColorSpace];
    if (rgb == nil || cmyk == nil)
        return 1;

    const double inks[] = {0.2, 0.4, 0.1, 0.3, 0.75};
    NSColor *ink = [NSColor colorWithColorSpace:cmyk components:inks count:5];
    if (ink == nil || ink.colorSpace != cmyk)
        return 2;
    double cyan = 0.0, magenta = 0.0, yellow = 0.0, black = 0.0;
    [ink getCyan:&cyan magenta:&magenta yellow:&yellow black:&black alpha:NULL];
    if (cyan < 0.19 || cyan > 0.21 || magenta < 0.39 || magenta > 0.41 ||
        yellow < 0.09 || yellow > 0.11 || black < 0.29 || black > 0.31)
        return 3;

    NSColor *converted = [ink colorUsingColorSpace:rgb];
    if (converted == nil || converted.colorSpace != rgb)
        return 4;

    NSColorList *catalog = [[NSColorList alloc]
        initWithName:@"NSColor profiles batch fixture"];
    NSColor *sample = [NSColor colorWithCalibratedRed:0.2 green:0.4
                                                 blue:0.6 alpha:1.0];
    [catalog setColor:sample forKey:@"Sample"];
    if ([NSColor colorWithCatalogName:catalog.name colorName:@"Sample"] != sample)
        return 5;

    NSColor *same = [NSColor colorWithCalibratedRed:sample.redComponent
        green:sample.greenComponent blue:sample.blueComponent
        alpha:sample.alphaComponent];
    if (![sample isEqual:same] || sample.hash != same.hash)
        return 6;
    return 0;
}
