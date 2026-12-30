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
    return 0;
}
