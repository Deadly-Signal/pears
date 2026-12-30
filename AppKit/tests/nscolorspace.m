// SPDX-License-Identifier: MIT
// Cross-link fixture for Finder's NSColorSpace class import and CoreGraphics bridge.
#import <AppKit/NSColorSpace.h>
#import <CoreGraphics/CGColor.h>

int main(void)
{
    NSColorSpace *rgb = [NSColorSpace sRGBColorSpace];
    if (rgb == nil || rgb.colorSpaceModel != NSColorSpaceModelRGB ||
        rgb.numberOfColorComponents != 3 || rgb.CGColorSpace == NULL)
        return 1;
    NSColorSpace *extendedRGB = [NSColorSpace extendedSRGBColorSpace];
    if (extendedRGB == nil || !extendedRGB.allowsExtendedRange ||
        rgb.allowsExtendedRange)
        return 14;
    NSString *localizedName = rgb.localizedName;
    if (localizedName == nil || localizedName.length == 0 ||
        ![localizedName isEqualToString:rgb.localizedName])
        return 9;
    NSColorSpace *copy = [NSColorSpace colorSpaceForCGColorSpace:rgb.CGColorSpace];
    if (![rgb isEqual:copy] || rgb.hash != copy.hash ||
        [rgb isEqual:[NSColorSpace genericRGBColorSpace]] ||
        [NSColorSpace availableColorSpacesWithModel:
                                NSColorSpaceModelRGB].count == 0)
        return 2;
    if ([rgb _newCGColorByConvertingCGColor:NULL] != NULL)
        return 7;
    CGColorRef sourceColor = CGColorCreateGenericRGB(0.25, 0.5, 0.75, 0.8);
    CGColorRef convertedColor =
        [rgb _newCGColorByConvertingCGColor:sourceColor];
    if (sourceColor == NULL)
        return 8;
    if (convertedColor == NULL ||
        CGColorGetColorSpace(convertedColor) != rgb.CGColorSpace ||
        CGColorGetNumberOfComponents(convertedColor) != 4 ||
        CGColorGetAlpha(convertedColor) < 0.79 ||
        CGColorGetAlpha(convertedColor) > 0.81) {
        if (convertedColor != NULL)
            CGColorRelease(convertedColor);
        CGColorRelease(sourceColor);
        return 8;
    }
    CGColorRelease(convertedColor);
    CGColorRelease(sourceColor);

    NSData *profile = rgb.ICCProfileData;
    NSColorSpace *profileSpace =
        [[NSColorSpace alloc] initWithICCProfileData:profile];
    NSColorSpace *profileCopy =
        [[NSColorSpace alloc] initWithICCProfileData:profile];
    if (profile == nil || profileSpace == nil ||
        profileCopy == nil ||
        profileSpace.colorSpaceModel != NSColorSpaceModelRGB ||
        ![profileSpace.ICCProfileData isEqualToData:profile] ||
        ![profileSpace isEqual:profileCopy] || profileSpace.hash != profileCopy.hash)
        return 3;

    NSMutableData *containerData = [profile mutableCopy];
    const unsigned char trailingContainerBytes[] = { 0x50, 0x45, 0x41, 0x52 };
    [containerData appendBytes:trailingContainerBytes
                        length:sizeof(trailingContainerBytes)];
    NSColorSpace *containerProfile =
        [[NSColorSpace alloc] initWithICCProfileData:containerData];
    if (containerProfile == nil ||
        ![containerProfile.ICCProfileData isEqualToData:profile])
        return 4;

    const unsigned char malformedProfile[8] = { 'a', 'c', 's', 'p' };
    NSData *malformed = [NSData dataWithBytes:malformedProfile
                                        length:sizeof(malformedProfile)];
    if ([[NSColorSpace alloc] initWithICCProfileData:malformed] != nil)
        return 5;

    NSColorSpace *adobe = [NSColorSpace adobeRGB1998ColorSpace];
    NSColorSpace *p3 = [NSColorSpace DCIP3ColorSpace];
    if (adobe == nil || p3 == nil || [adobe isEqual:p3])
        return 6;
    NSColorSpace *extendedGray =
        [NSColorSpace extendedGenericGamma22GrayColorSpace];
    NSArray *graySpaces =
        [NSColorSpace availableColorSpacesWithModel:NSColorSpaceModelGray];
    if (extendedGray == nil ||
        extendedGray.colorSpaceModel != NSColorSpaceModelGray ||
        ![graySpaces containsObject:extendedGray])
        return 11;
    for (NSColorSpace *space in graySpaces)
        if (space.colorSpaceModel != NSColorSpaceModelGray)
            return 12;
    NSArray *allSpaces =
        [NSColorSpace availableColorSpacesWithModel:NSColorSpaceModelUnknown];
    if (![allSpaces containsObject:extendedGray] ||
        [NSColorSpace availableColorSpacesWithModel:NSColorSpaceModelLAB].count != 0)
        return 13;
    if (profileSpace.localizedName == nil ||
        profileSpace.localizedName.length == 0)
        return 10;
    return 0;
}
