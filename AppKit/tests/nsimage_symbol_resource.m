// SPDX-License-Identifier: MIT
// Static compatibility fixture; compiled for the target, not run on the host.
#import <AppKit/NSImage.h>
#import <AppKit/NSCustomResource.h>
#import <AppKit/NSImageSymbolConfiguration.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSKeyedUnarchiver.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSData.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <CoreGraphics/CGImageDestination.h>

static NSData *fixture_png_data(void)
{
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    if (colorSpace == NULL)
        return nil;
    CGContextRef context = CGBitmapContextCreate(NULL, 2, 2, 8, 8, colorSpace,
        kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(colorSpace);
    if (context == NULL)
        return nil;
    CGContextSetRGBFillColor(context, 0.2, 0.4, 0.8, 1.0);
    CGContextFillRect(context, CGRectMake(0, 0, 2, 2));
    CGImageRef image = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    if (image == NULL)
        return nil;
    NSMutableData *data = [[NSMutableData alloc] init];
    CGImageDestinationRef destination = CGImageDestinationCreateWithData(
        (__bridge CFMutableDataRef)data, CFSTR("public.png"), 1, NULL);
    if (destination != NULL) {
        CGImageDestinationAddImage(destination, image, NULL);
        (void)CGImageDestinationFinalize(destination);
        CFRelease(destination);
    }
    CGImageRelease(image);
    return data;
}

int main(void)
{
    NSImage *first = [NSImage imageWithSystemSymbolName:@"gearshape"];
    NSImage *same = [NSImage imageWithSystemSymbolName:@"gearshape"];
    NSImage *named = [NSImage imageWithSystemSymbolName:@"gearshape"
        accessibilityDescription:@"Settings"];
    NSImageSymbolConfiguration *configuration =
        [NSImageSymbolConfiguration configurationWithPointSize:24.0 weight:0.0];
    NSImage *configured = [first imageWithSymbolConfiguration:configuration];
    NSCustomResource *resource = [[NSCustomResource alloc] init];
    NSData *png = fixture_png_data();
    NSImage *decoded = [[NSImage alloc] initWithData:png];
    NSBundle *bundle = [NSBundle bundleForClass:[NSImage class]];
    [NSCustomResource pushBundleForImageSearch:bundle];
    BOOL bundleStackWorks = [NSCustomResource bundleForImageSearch] == bundle;
    [NSCustomResource popBundleForImageSearch];
    resource.resourceName = @"fixture";
    resource.imageIsTemplate = @YES;
    resource.imageSymbolConfiguration = configuration;
    NSCustomResource *roundTrip = [NSKeyedUnarchiver unarchivedObjectOfClass:
        [NSCustomResource class] fromData:[NSKeyedArchiver archivedDataWithRootObject:resource]
        error:NULL];
    BOOL layoutMatches = class_getInstanceSize([NSImage class]) == 156 &&
        class_getInstanceSize([NSCustomResource class]) == 56;
    BOOL symbolMatches = first != nil && first == same &&
        [first._symbolName isEqualToString:@"gearshape"] &&
        [named.accessibilityDescription isEqualToString:@"Settings"] &&
        configured.size.width == 24.0 && configured.isTemplate == first.isTemplate;
    BOOL resourcesMatch = bundleStackWorks && decoded != nil && roundTrip != nil &&
        [roundTrip.resourceName isEqualToString:@"fixture"];
    return layoutMatches && symbolMatches && resourcesMatch ? 0 : 1;
}
