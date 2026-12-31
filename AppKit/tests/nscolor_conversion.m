// SPDX-License-Identifier: MIT
// Cross-build/link fixture for device color construction and conversion.
#import <AppKit/NSColor.h>
#import <AppKit/NSColorSpace.h>
#import <AppKit/NSImage.h>

int main(void)
{
    NSColor *device = [NSColor colorWithDeviceRed:0.2 green:0.4 blue:0.6 alpha:0.8];
    if (device.redComponent != 0.2 || device.greenComponent != 0.4 ||
        device.blueComponent != 0.6 || device.alphaComponent != 0.8)
        return 1;
    if (device.colorSpace.colorSpaceModel != NSColorSpaceModelRGB ||
        ![device.colorSpace _isDeviceColorSpace])
        return 13;
    if (device.numberOfComponents != 4 ||
        device.cyanComponent != 0.8 || device.magentaComponent != 0.6 ||
        device.yellowComponent != 0.4 || device.blackComponent != 0.8)
        return 2;

    NSColor *clamped = [NSColor colorWithDeviceRed:1.5 green:-0.25 blue:0.5 alpha:2.0];
    if (clamped.redComponent != 1.0 || clamped.greenComponent != 0.0 ||
        clamped.blueComponent != 0.5 || clamped.alphaComponent != 1.0)
        return 3;

    NSColor *gray = [NSColor colorWithDeviceWhite:0.75 alpha:0.5];
    if (gray.redComponent != 0.75 || gray.greenComponent != 0.75 ||
        gray.blueComponent != 0.75 || gray.alphaComponent != 0.5 ||
        gray.colorSpace.colorSpaceModel != NSColorSpaceModelGray ||
        ![gray.colorSpace _isDeviceColorSpace])
        return 4;

    NSColor *cmyk = [NSColor colorWithDeviceCyan:0.25 magenta:0.5
                                           yellow:0.75 black:0.2 alpha:1.0];
    if (cmyk.redComponent != 0.6 || cmyk.greenComponent != 0.4 ||
        cmyk.blueComponent != 0.2 || cmyk.alphaComponent != 1.0)
        return 5;

    NSColorSpace *rgbSpace = [NSColorSpace genericRGBColorSpace];
    NSColor *fromSpace = [NSColor colorWithColorSpace:rgbSpace
        components:(double[]){0.1, 0.3, 0.5, 0.7} count:4];
    if (fromSpace.redComponent != 0.1 || fromSpace.greenComponent != 0.3 ||
        fromSpace.blueComponent != 0.5 || fromSpace.alphaComponent != 0.7)
        return 6;
    NSColor *converted = [fromSpace colorUsingColorSpace:rgbSpace];
    if (converted == nil || converted.redComponent != 0.1 ||
        converted.greenComponent != 0.3 || converted.blueComponent != 0.5)
        return 7;
    NSColorSpace *cmykSpace = [NSColorSpace genericCMYKColorSpace];
    NSColor *nativeCMYK = [NSColor colorWithColorSpace:cmykSpace
        components:(double[]){0.2, 0.3, 0.4, 0.1, 0.9} count:5];
    double roundTrip[5] = {0.0};
    if (nativeCMYK == nil || nativeCMYK.numberOfComponents != 5)
        return 11;
    [nativeCMYK getComponents:roundTrip];
    if (roundTrip[0] != 0.2 || roundTrip[1] != 0.3 ||
        roundTrip[2] != 0.4 || roundTrip[3] != 0.1 ||
        roundTrip[4] != 0.9)
        return 12;

    NSColor *altered = [device colorWithAlphaComponent:0.25];
    NSColor *blended = [device blendedColorWithFraction:0.5
                                               ofColor:[NSColor whiteColor]];
    if (altered.alphaComponent != 0.25 || blended.redComponent != 0.6 ||
        ![device isEqual:[NSColor colorWithDeviceRed:0.2 green:0.4
                                                 blue:0.6 alpha:0.8]] ||
        device.hash != [NSColor colorWithDeviceRed:0.2 green:0.4
                                              blue:0.6 alpha:0.8].hash)
        return 8;

    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(8.0, 8.0)];
    NSColor *pattern = [NSColor colorWithPatternImage:image];
    NSColor *translucentPattern = [pattern colorWithAlphaComponent:0.35];
    if (pattern == nil || pattern.patternImage != image ||
        pattern.alphaComponent != 1.0 ||
        pattern.colorSpace.colorSpaceModel != NSColorSpaceModelPattern ||
        [pattern colorUsingColorSpace:rgbSpace] != nil ||
        translucentPattern.patternImage != image ||
        translucentPattern.alphaComponent != 0.35 ||
        [translucentPattern colorUsingColorSpace:pattern.colorSpace] != translucentPattern ||
        [translucentPattern isEqual:pattern] ||
        translucentPattern.hash == pattern.hash ||
        ![pattern isEqual:[NSColor colorWithPatternImage:image]] ||
        pattern.hash != [NSColor colorWithPatternImage:image].hash)
        return 9;
    if ([NSColor colorWithPatternImage:nil] != nil)
        return 10;
    return 0;
}
