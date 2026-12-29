// SPDX-License-Identifier: MIT
// Cross-link fixture for Finder's NSColorSpace class import and CoreGraphics bridge.
#import <AppKit/NSColorSpace.h>

int main(void)
{
    NSColorSpace *rgb = [NSColorSpace sRGBColorSpace];
    if (rgb == nil || rgb.colorSpaceModel != NSColorSpaceModelRGB ||
        rgb.numberOfColorComponents != 3 || rgb.CGColorSpace == NULL)
        return 1;
    NSColorSpace *copy = [NSColorSpace colorSpaceForCGColorSpace:rgb.CGColorSpace];
    if (![rgb isEqual:copy] || [NSColorSpace availableColorSpacesWithModel:
                                NSColorSpaceModelRGB].count == 0)
        return 2;
    return 0;
}
