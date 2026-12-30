// SPDX-License-Identifier: MIT
// Cross-link NSImage file/source initializers and the NSImageView subset.
#import <AppKit/NSImage.h>
#import <AppKit/NSImageView.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSString.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <CoreGraphics/CGContext.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

@interface PearsImageSizeHint : NSObject
@property (nonatomic) NSSize sizeValue;
@end

@implementation PearsImageSizeHint
@end

@interface PearsImageHintMap : NSObject
@property (nonatomic, strong) id value;
- (id)objectForKey:(id)key;
@end

@implementation PearsImageHintMap
- (id)objectForKey:(id)key
{
    return [key isEqual:@"NSImageHintRepSize"] ? self.value : nil;
}
@end

static int test_multi_resolution_file_backing(void)
{
    const char *temporaryRoot = getenv("TMPDIR");
    if (temporaryRoot == NULL || temporaryRoot[0] == '\0')
        temporaryRoot = "/tmp";
    char directory[PATH_MAX];
    int written = snprintf(directory, sizeof(directory),
                           "%s/pears-image-resolution.XXXXXX", temporaryRoot);
    if (written <= 0 || (size_t)written >= sizeof(directory) ||
        mkdtemp(directory) == NULL)
        return 70;

    char basePath[PATH_MAX];
    char highPath[PATH_MAX];
    written = snprintf(basePath, sizeof(basePath), "%s/icon.png", directory);
    if (written <= 0 || (size_t)written >= sizeof(basePath))
        return 71;
    written = snprintf(highPath, sizeof(highPath), "%s/icon@2x.png", directory);
    if (written <= 0 || (size_t)written >= sizeof(highPath))
        return 72;

    NSData *basePNG = [[NSData alloc] initWithBase64EncodedString:
        @"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGNgYPj/HwADAgH/5ncLrgAAAABJRU5ErkJggg=="
        options:0];
    NSData *highPNG = [[NSData alloc] initWithBase64EncodedString:
        @"iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAEUlEQVR4nGP4z8DwH4QZYAwAR8oH+WdZbrcAAAAASUVORK5CYII="
        options:0];
    NSString *baseFile = [NSString stringWithUTF8String:basePath];
    NSString *highFile = [NSString stringWithUTF8String:highPath];
    if (basePNG == nil || highPNG == nil ||
        ![basePNG writeToFile:baseFile atomically:NO] ||
        ![highPNG writeToFile:highFile atomically:NO]) {
        unlink(basePath);
        unlink(highPath);
        rmdir(directory);
        return 73;
    }

    NSImage *image = [[NSImage alloc] initWithContentsOfFile:baseFile];
    int result = 74;
    if (image != nil && image.isValid && image.size.width == 1.0 &&
        image.size.height == 1.0) {
        unsigned char pixels[16] = {0};
        CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
        CGContextRef bitmap = colorSpace == NULL ? NULL : CGBitmapContextCreate(
            pixels, 2, 2, 8, 8, colorSpace,
            kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
        if (bitmap != NULL) {
            NSGraphicsContext *priorContext = [NSGraphicsContext currentContext];
            NSGraphicsContext *context = [[NSGraphicsContext alloc]
                initWithCGContext:bitmap];
            [NSGraphicsContext setCurrentContext:context];
            CGContextScaleCTM(bitmap, 2.0, 2.0);
            NSArray *imageRepresentations = image.representations;
            if (imageRepresentations.count != 2 ||
                [image bestRepresentationForRect:NSMakeRect(0, 0, 1, 1)
                                          context:context hints:nil] !=
                    imageRepresentations[1]) {
                [NSGraphicsContext setCurrentContext:priorContext];
                CGContextRelease(bitmap);
                if (colorSpace != NULL)
                    CGColorSpaceRelease(colorSpace);
                unlink(basePath);
                unlink(highPath);
                rmdir(directory);
                return 76;
            }
            PearsImageSizeHint *smallHint = [[PearsImageSizeHint alloc] init];
            smallHint.sizeValue = NSMakeSize(1.0, 1.0);
            PearsImageSizeHint *largeHint = [[PearsImageSizeHint alloc] init];
            largeHint.sizeValue = NSMakeSize(2.0, 2.0);
            PearsImageHintMap *smallHints = [[PearsImageHintMap alloc] init];
            smallHints.value = smallHint;
            PearsImageHintMap *largeHints = [[PearsImageHintMap alloc] init];
            largeHints.value = largeHint;
            if ([image bestRepresentationForRect:NSMakeRect(0, 0, 1, 1)
                                          context:nil
                                            hints:(NSDictionary *)smallHints] !=
                    imageRepresentations[0] ||
                [image bestRepresentationForRect:NSMakeRect(0, 0, 1, 1)
                                          context:nil
                                            hints:(NSDictionary *)largeHints] !=
                    imageRepresentations[1]) {
                [NSGraphicsContext setCurrentContext:priorContext];
                CGContextRelease(bitmap);
                if (colorSpace != NULL)
                    CGColorSpaceRelease(colorSpace);
                unlink(basePath);
                unlink(highPath);
                rmdir(directory);
                return 77;
            }
            [image drawInRect:NSMakeRect(0, 0, 1, 1)
                     fromRect:NSZeroRect
                    operation:NSCompositeCopy
                     fraction:1.0];
            [NSGraphicsContext setCurrentContext:priorContext];
            result = pixels[0] > pixels[2] ? 0 : 75;
            CGContextRelease(bitmap);
        }
        if (colorSpace != NULL)
            CGColorSpaceRelease(colorSpace);
    }
    unlink(basePath);
    unlink(highPath);
    rmdir(directory);
    return result;
}

int main(void)
{
    int multiResolutionResult = test_multi_resolution_file_backing();
    if (multiResolutionResult != 0)
        return multiResolutionResult;
    if ([NSImage imageNamed:nil] != nil ||
        [NSImage imageNamed:@""] != nil ||
        [NSImage imageNamed:@"pears-fixture-resource-that-does-not-exist"] != nil)
        return 7;
    NSImage *frameworkImage = [NSImage imageNamed:@"NSApplicationIcon"];
    NSImage *repeatedFrameworkImage = [NSImage imageNamed:@"NSApplicationIcon"];
    if (frameworkImage != nil &&
        (frameworkImage != repeatedFrameworkImage || !frameworkImage.isValid ||
         ![frameworkImage.name isEqualToString:@"NSApplicationIcon"]))
        return 8;

    if ([[NSImage alloc] initWithContentsOfFile:nil] != nil ||
        [[NSImage alloc] initWithContentsOfURL:nil] != nil ||
        [[NSImage alloc] initWithCGImage:NULL size:NSZeroSize] != nil)
        return 1;

    NSImage *registeredImage = [[NSImage alloc] initWithSize:NSMakeSize(7, 9)];
    [NSImage registerImage:registeredImage forName:@"pears-registered-image"];
    if ([NSImage imageNamed:@"pears-registered-image"] != registeredImage ||
        [NSImage _accessibilityImageName:@"pears-registered-image"] !=
            registeredImage ||
        ![registeredImage.name isEqualToString:@"pears-registered-image"])
        return 17;
    [NSImage unregisterImageForName:@"pears-registered-image"];
    if ([NSImage imageNamed:@"pears-registered-image"] != nil)
        return 18;

    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(32, 24)];
    if (image == nil || !image.isValid || image.size.width != 32 ||
        image.size.height != 24 || image.representations.count != 0)
        return 2;
    unsigned char repPixels[4] = { 255, 0, 0, 255 };
    CGColorSpaceRef repColorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef repBitmap = repColorSpace == NULL ? NULL :
        CGBitmapContextCreate(repPixels, 1, 1, 8, 4, repColorSpace,
            kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGImageRef repImage = repBitmap == NULL ? NULL :
        CGBitmapContextCreateImage(repBitmap);
    NSImage *representedImage = repImage == NULL ? nil :
        [[NSImage alloc] initWithCGImage:repImage size:NSMakeSize(1, 1)];
    NSArray *initialRepresentations = representedImage.representations;
    if (representedImage == nil || initialRepresentations.count != 1)
        return 12;
    id representation = initialRepresentations[0];
    if ([representedImage bestRepresentationForRect:NSMakeRect(0, 0, 1, 1)
                                             context:nil
                                               hints:nil] != representation)
        return 21;
    if ([representedImage bestRepresentationForRect:NSZeroRect
                                             context:nil
                                               hints:nil] != nil)
        return 22;
    // A representation provider can supply a natural size until one is set.
    NSImage *derivedSizeImage = [[NSImage alloc] initWithSize:NSZeroSize];
    [derivedSizeImage addRepresentation:representation];
    if (derivedSizeImage.size.width != 1.0 ||
        derivedSizeImage.size.height != 1.0)
        return 19;
    [derivedSizeImage setSize:NSMakeSize(3.0, 4.0)];
    [derivedSizeImage setSize:NSZeroSize];
    if (derivedSizeImage.size.width != 1.0 ||
        derivedSizeImage.size.height != 1.0)
        return 20;
    [image addRepresentation:representation];
    [image addRepresentation:representation];
    NSArray *addedRepresentations = image.representations;
    if (addedRepresentations.count != 2 ||
        addedRepresentations[0] != representation ||
        addedRepresentations[1] != representation || !image.isValid)
        return 13;
    [image removeRepresentation:representation];
    if (image.representations.count != 1 ||
        image.representations[0] != representation)
        return 14;
    [image removeRepresentation:representation];
    if (image.representations.count != 0 || image.isValid)
        return 15;
    [image addRepresentation:representation];
    if (image.representations.count != 1 || !image.isValid)
        return 16;
    if (repImage != NULL)
        CGImageRelease(repImage);
    if (repBitmap != NULL)
        CGContextRelease(repBitmap);
    if (repColorSpace != NULL)
        CGColorSpaceRelease(repColorSpace);
    image.template = YES;
    image.cacheMode = 2;
    if (!image.isTemplate || image.cacheMode != 2)
        return 9;
    image.resizingMode = 2;
    if (image.resizingMode != 2)
        return 24;
    image.resizingMode = -1;
    if (image.resizingMode != -1)
        return 25;
    image.cacheMode = 3;
    if (image.cacheMode != 2)
        return 10;
    image.template = NO;
    if (image.isTemplate)
        return 11;

    image.backgroundColor = [NSColor colorWithCalibratedRed:0.2 green:0.4
                                                        blue:0.6 alpha:1.0];
    [image drawInRect:NSMakeRect(0, 0, 16, 12)
             fromRect:NSMakeRect(4, 3, 20, 15)
            operation:NSCompositeCopy
             fraction:0.75];
    [image drawInRect:NSMakeRect(16, 0, 16, 12)
             fromRect:NSZeroRect
            operation:NSCompositeSourceOver
             fraction:1.0];
    if (![image setName:@"desktop-icon"] ||
        ![image.name isEqualToString:@"desktop-icon"])
        return 3;

    NSImageView *view = [NSImageView imageViewWithImage:image];
    if (view == nil || view.image != image)
        return 4;
    view.imageAlignment = NSImageAlignBottomRight;
    view.imageScaling = NSImageScaleProportionallyUpOrDown;
    view.imageFrameStyle = NSImageFrameGroove;
    if (view.imageAlignment != NSImageAlignBottomRight ||
        view.imageScaling != NSImageScaleProportionallyUpOrDown ||
        view.imageFrameStyle != NSImageFrameGroove)
        return 5;
    // Reassigning identical presentation properties remains stable.
    view.imageAlignment = NSImageAlignBottomRight;
    view.imageScaling = NSImageScaleProportionallyUpOrDown;
    view.imageFrameStyle = NSImageFrameGroove;
    if (view.imageAlignment != NSImageAlignBottomRight ||
        view.imageScaling != NSImageScaleProportionallyUpOrDown ||
        view.imageFrameStyle != NSImageFrameGroove)
        return 6;

    view.imageAlignment = ~0ULL;
    view.imageScaling = ~0ULL;
    view.imageFrameStyle = ~0ULL;
    return view.imageAlignment == NSImageAlignCenter &&
                   view.imageScaling == NSImageScaleProportionallyDown &&
                   view.imageFrameStyle == NSImageFrameNone
                ? 0
                : 7;
}
