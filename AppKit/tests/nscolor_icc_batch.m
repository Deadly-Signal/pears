// SPDX-License-Identifier: MIT
// ICC profile, conversion, and Tahoe special-color-space catalog checks.
#import <AppKit/NSColorSpace.h>
#import <CoreGraphics/CGColor.h>

int main(void)
{
    NSColorSpace *rgb = [NSColorSpace sRGBColorSpace];
    NSData *profile = rgb.ICCProfileData;
    NSColorSpace *decoded =
        [[NSColorSpace alloc] initWithICCProfileData:profile];
    if (rgb == nil || profile == nil || decoded == nil ||
        decoded.colorSpaceModel != NSColorSpaceModelRGB ||
        decoded.numberOfColorComponents != 3 ||
        ![decoded.ICCProfileData isEqualToData:profile])
        return 1;

    NSColorSpace *inverted = [NSColorSpace _invertedGenericGrayColorSpace];
    NSColorSpace *invertedDevice = [NSColorSpace _invertedDeviceGrayColorSpace];
    if (inverted == nil || invertedDevice == nil ||
        inverted.colorSpaceModel != NSColorSpaceModelDeviceN ||
        inverted.numberOfColorComponents != 1 ||
        invertedDevice.colorSpaceModel != NSColorSpaceModelDeviceN)
        return 2;

    for (int identifier = 1; identifier <= 17; ++identifier) {
        NSColorSpace *space = [NSColorSpace specialColorSpaceWithID:identifier];
        if (space == nil)
            return 3;
        if (identifier == 5 && space.colorSpaceModel != NSColorSpaceModelGray)
            return 4;
    }
    if ([NSColorSpace specialColorSpaceWithID:0] != nil ||
        [NSColorSpace specialColorSpaceWithID:18] != nil)
        return 5;

    CGColorRef source = CGColorCreateGenericRGB(0.2, 0.4, 0.6, 0.75);
    CGColorRef result = [rgb _newCGColorByConvertingCGColor:source];
    BOOL converted = source != NULL && result != NULL &&
        CGColorGetNumberOfComponents(result) == 4 &&
        CGColorGetAlpha(result) > 0.74 && CGColorGetAlpha(result) < 0.76;
    if (result != NULL)
        CGColorRelease(result);
    if (source != NULL)
        CGColorRelease(source);
    return converted ? 0 : 6;
}
