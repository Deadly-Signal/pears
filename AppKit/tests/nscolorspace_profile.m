// SPDX-License-Identifier: MIT
// Profile construction, catalog lookup, model filtering, and conversion sanity.
#import <AppKit/NSColorSpace.h>
#import <CoreGraphics/CGColor.h>

int main(void)
{
    NSColorSpace *rgb = [NSColorSpace sRGBColorSpace];
    if (rgb == nil || rgb.colorSpaceModel != NSColorSpaceModelRGB ||
        rgb.numberOfColorComponents != 3)
        return 1;

    NSData *profile = rgb.ICCProfileData;
    NSColorSpace *loaded =
        [[NSColorSpace alloc] initWithICCProfileData:profile];
    if (profile == nil || loaded == nil ||
        loaded.colorSpaceModel != NSColorSpaceModelRGB ||
        ![loaded.ICCProfileData isEqualToData:profile])
        return 2;

    NSColorSpace *catalog = [NSColorSpace specialColorSpaceWithID:0];
    if (catalog == nil || ![catalog isEqual:rgb] ||
        [NSColorSpace specialColorSpaceWithID:-1] != nil ||
        [NSColorSpace specialColorSpaceWithID:1000] != nil)
        return 3;

    NSArray *graySpaces =
        [NSColorSpace availableColorSpacesWithModel:NSColorSpaceModelGray];
    for (NSColorSpace *space in graySpaces)
        if (space.colorSpaceModel != NSColorSpaceModelGray)
            return 4;

    CGColorRef source = CGColorCreateGenericRGB(0.2, 0.4, 0.6, 0.75);
    CGColorRef converted = [rgb _newCGColorByConvertingCGColor:source];
    BOOL valid = source != NULL && converted != NULL &&
        CGColorGetNumberOfComponents(converted) == 4 &&
        CGColorGetAlpha(converted) > 0.74 &&
        CGColorGetAlpha(converted) < 0.76;
    if (converted != NULL)
        CGColorRelease(converted);
    if (source != NULL)
        CGColorRelease(source);
    return valid ? 0 : 5;
}
