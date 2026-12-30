// SPDX-License-Identifier: MIT
// Focused NSImage representation-provider size synchronization checks.
#import <AppKit/NSImage.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGColorSpace.h>

int test_nsimage_representation_size_sync(void)
{
    unsigned char pixels[4] = { 0, 0, 0, 255 };
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef bitmap = colorSpace == NULL ? NULL :
        CGBitmapContextCreate(pixels, 2, 3, 8, 8, colorSpace,
            kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGImageRef raster = bitmap == NULL ? NULL :
        CGBitmapContextCreateImage(bitmap);
    NSImage *image = [[NSImage alloc] initWithSize:NSZeroSize];
    NSImage *other = raster == NULL ? nil :
        [[NSImage alloc] initWithCGImage:raster size:NSMakeSize(5, 7)];
    id representation = other.representations.firstObject;
    int result = 0;
    if (image == nil || representation == nil) {
        result = 1;
    } else {
        [image addRepresentation:representation];
        if (image.representations.count != 1 || image.size.width != 2.0 ||
            image.size.height != 3.0)
            result = 2;
        [image setSize:NSMakeSize(11.0, 13.0)];
        [image addRepresentation:representation];
        if (result == 0 && (image.size.width != 11.0 ||
                            image.size.height != 13.0))
            result = 3;
        [image removeRepresentation:representation];
        if (result == 0 && (image.representations.count != 1 ||
                            image.size.width != 11.0 ||
                            image.size.height != 13.0))
            result = 4;
        [image setSize:NSZeroSize];
        [image removeRepresentation:representation];
        if (result == 0 && (image.representations.count != 0 ||
                            image.size.width != 0.0 ||
                            image.size.height != 0.0))
            result = 5;
    }
    if (raster != NULL)
        CGImageRelease(raster);
    if (bitmap != NULL)
        CGContextRelease(bitmap);
    if (colorSpace != NULL)
        CGColorSpaceRelease(colorSpace);
    return result;
}

int test_nsimage_color_space_hint_falls_back_safely(void)
{
    unsigned char pixels[4] = { 0, 0, 0, 255 };
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef bitmap = colorSpace == NULL ? NULL :
        CGBitmapContextCreate(pixels, 2, 3, 8, 8, colorSpace,
            kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGImageRef raster = bitmap == NULL ? NULL :
        CGBitmapContextCreateImage(bitmap);
    NSImage *image = raster == NULL ? nil :
        [[NSImage alloc] initWithCGImage:raster size:NSMakeSize(2.0, 3.0)];
    NSDictionary *hints = @{ @"NSImageHintColorSpace": @"invalid" };
    id selected = image == nil ? nil :
        [image bestRepresentationForRect:NSMakeRect(0.0, 0.0, 2.0, 3.0)
            context:nil hints:hints];
    int result = selected == image.representations.firstObject ? 0 : 1;
    if (raster != NULL)
        CGImageRelease(raster);
    if (bitmap != NULL)
        CGContextRelease(bitmap);
    if (colorSpace != NULL)
        CGColorSpaceRelease(colorSpace);
    return result;
}
