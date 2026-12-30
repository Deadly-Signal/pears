// SPDX-License-Identifier: MIT
#import <AppKit/NSImage.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <CoreGraphics/CGImageSource.h>
#import <CoreGraphics/CGImageProperties.h>
#import <CoreGraphics/CGContext.h>
#import <CoreFoundation/CFDictionary.h>
#import <CoreFoundation/CFNumber.h>
#import <objc/message.h>
#import <math.h>

enum {
    PearsImageMaximumDimension = 16384,
    PearsImageMaximumPixels = 64 * 1024 * 1024,
};

static NSMutableDictionary *PearsNamedImageCache;

static NSMutableDictionary *PearsImageNamedCache(void)
{
    @synchronized ([NSImage class]) {
        if (PearsNamedImageCache == nil)
            PearsNamedImageCache = [[NSMutableDictionary alloc] init];
        return PearsNamedImageCache;
    }
}

static NSImage *PearsImageNamedInBundle(Class imageClass, NSString *name,
                                        NSBundle *bundle)
{
    if (bundle == nil)
        return nil;

    static NSString * const extensions[] = {
        @"png", @"pdf", @"tiff", @"tif", @"jpg", @"jpeg", @"gif", @"icns"
    };
    NSString *path = [bundle pathForResource:name ofType:@""];
    if (path != nil) {
        NSImage *image = [[imageClass alloc] initWithContentsOfFile:path];
        if (image != nil)
            return image;
    }
    for (NSUInteger index = 0;
         index < sizeof(extensions) / sizeof(extensions[0]); index++) {
        path = [bundle pathForResource:name ofType:extensions[index]];
        if (path == nil)
            continue;
        NSImage *image = [[imageClass alloc] initWithContentsOfFile:path];
        if (image != nil)
            return image;
    }
    return nil;
}

static BOOL PearsImageBundleWasSearched(NSArray *searchedBundles,
                                        NSBundle *candidate)
{
    if (candidate == nil)
        return YES;
    for (NSBundle *searched in searchedBundles)
        if (searched == candidate)
            return YES;
    return NO;
}

static NSImage *PearsImageNamedInLoadedBundles(Class imageClass, NSString *name,
                                                NSMutableArray *searchedBundles)
{
    SEL allBundlesSelector = @selector(allBundles);
    if (![NSBundle respondsToSelector:allBundlesSelector])
        return nil;
    id loadedBundles = ((id (*)(id, SEL))objc_msgSend)([NSBundle class],
                                                        allBundlesSelector);
    if (![loadedBundles isKindOfClass:[NSArray class]])
        return nil;

    for (id candidate in loadedBundles) {
        if (![candidate isKindOfClass:[NSBundle class]] ||
            PearsImageBundleWasSearched(searchedBundles, candidate))
            continue;
        NSImage *image = PearsImageNamedInBundle(imageClass, name, candidate);
        [searchedBundles addObject:candidate];
        if (image != nil)
            return image;
    }

    SEL allFrameworksSelector = @selector(allFrameworks);
    if (![NSBundle respondsToSelector:allFrameworksSelector])
        return nil;
    id loadedFrameworks = ((id (*)(id, SEL))objc_msgSend)([NSBundle class],
                                                          allFrameworksSelector);
    if (![loadedFrameworks isKindOfClass:[NSArray class]])
        return nil;
    for (id candidate in loadedFrameworks) {
        if (![candidate isKindOfClass:[NSBundle class]] ||
            PearsImageBundleWasSearched(searchedBundles, candidate))
            continue;
        NSImage *image = PearsImageNamedInBundle(imageClass, name, candidate);
        [searchedBundles addObject:candidate];
        if (image != nil)
            return image;
    }
    return nil;
}

@interface PearsCGImageRepresentation : NSObject {
@public
    CGImageRef image;
    size_t pixelWidth;
    size_t pixelHeight;
}
- (instancetype)initWithCGImage:(CGImageRef)source;
@end

@implementation PearsCGImageRepresentation
- (instancetype)initWithCGImage:(CGImageRef)source
{
    self = [super init];
    if (self != nil && source != NULL) {
        image = CGImageRetain(source);
        pixelWidth = CGImageGetWidth(source);
        pixelHeight = CGImageGetHeight(source);
    }
    return self;
}

- (void)dealloc
{
    if (image != NULL)
        CGImageRelease(image);
}
@end

static BOOL image_dimensions_are_supported(int64_t width, int64_t height)
{
    if (width <= 0 || height <= 0 || width > PearsImageMaximumDimension ||
        height > PearsImageMaximumDimension)
        return NO;
    return (uint64_t)width * (uint64_t)height <= PearsImageMaximumPixels;
}

static BOOL read_image_dimensions(CGImageSourceRef source, int64_t *width,
                                  int64_t *height)
{
    if (source == NULL || CGImageSourceGetCount(source) == 0)
        return NO;
    CFDictionaryRef properties =
        CGImageSourceCopyPropertiesAtIndex(source, 0, NULL);
    if (properties == NULL)
        return NO;
    CFNumberRef widthNumber = CFDictionaryGetValue(
        properties, kCGImagePropertyPixelWidth);
    CFNumberRef heightNumber = CFDictionaryGetValue(
        properties, kCGImagePropertyPixelHeight);
    int64_t decodedWidth = 0;
    int64_t decodedHeight = 0;
    BOOL valid = widthNumber != NULL && heightNumber != NULL &&
        CFNumberGetValue(widthNumber, kCFNumberSInt64Type, &decodedWidth) &&
        CFNumberGetValue(heightNumber, kCFNumberSInt64Type, &decodedHeight) &&
        image_dimensions_are_supported(decodedWidth, decodedHeight);
    CFRelease(properties);
    if (!valid)
        return NO;
    *width = decodedWidth;
    *height = decodedHeight;
    return YES;
}

static BOOL image_blend_mode(NSCompositingOperation operation, CGBlendMode *mode)
{
    switch (operation) {
        case NSCompositeClear: *mode = kCGBlendModeClear; return YES;
        case NSCompositeCopy: *mode = kCGBlendModeCopy; return YES;
        case NSCompositeSourceOver: *mode = kCGBlendModeNormal; return YES;
        case NSCompositeSourceIn: *mode = kCGBlendModeSourceIn; return YES;
        case NSCompositeSourceOut: *mode = kCGBlendModeSourceOut; return YES;
        case NSCompositeSourceAtop: *mode = kCGBlendModeSourceAtop; return YES;
        case NSCompositeDestinationOver: *mode = kCGBlendModeDestinationOver; return YES;
        case NSCompositeDestinationIn: *mode = kCGBlendModeDestinationIn; return YES;
        case NSCompositeDestinationOut: *mode = kCGBlendModeDestinationOut; return YES;
        case NSCompositeDestinationAtop: *mode = kCGBlendModeDestinationAtop; return YES;
        case NSCompositeXOR: *mode = kCGBlendModeXOR; return YES;
        case NSCompositePlusDarker: *mode = kCGBlendModePlusDarker; return YES;
        case NSCompositePlusLighter: *mode = kCGBlendModePlusLighter; return YES;
        default: return NO;
    }
}

static BOOL image_source_crop(NSRect requested, NSSize imageSize,
                              size_t pixelWidth, size_t pixelHeight,
                              NSRect destination, CGRect *pixelCrop,
                              NSRect *croppedDestination)
{
    BOOL fullImage = requested.origin.x == 0.0 && requested.origin.y == 0.0 &&
                     requested.size.width == 0.0 && requested.size.height == 0.0;
    if (fullImage)
        requested = NSMakeRect(0.0, 0.0, imageSize.width, imageSize.height);
    if (!isfinite(requested.origin.x) || !isfinite(requested.origin.y) ||
        !isfinite(requested.size.width) || !isfinite(requested.size.height) ||
        requested.size.width <= 0.0 || requested.size.height <= 0.0 ||
        imageSize.width <= 0.0 || imageSize.height <= 0.0)
        return NO;

    double sourceLeft = fmax(0.0, requested.origin.x);
    double sourceBottom = fmax(0.0, requested.origin.y);
    double sourceRight = fmin(imageSize.width,
                              requested.origin.x + requested.size.width);
    double sourceTop = fmin(imageSize.height,
                            requested.origin.y + requested.size.height);
    if (!(sourceRight > sourceLeft && sourceTop > sourceBottom))
        return NO;

    double leftFraction = (sourceLeft - requested.origin.x) / requested.size.width;
    double bottomFraction = (sourceBottom - requested.origin.y) / requested.size.height;
    double widthFraction = (sourceRight - sourceLeft) / requested.size.width;
    double heightFraction = (sourceTop - sourceBottom) / requested.size.height;
    *croppedDestination = NSMakeRect(
        destination.origin.x + destination.size.width * leftFraction,
        destination.origin.y + destination.size.height * bottomFraction,
        destination.size.width * widthFraction,
        destination.size.height * heightFraction);
    double scaleX = (double)pixelWidth / imageSize.width;
    double scaleY = (double)pixelHeight / imageSize.height;
    double pixelLeft = floor(sourceLeft * scaleX);
    double pixelRight = ceil(sourceRight * scaleX);
    // NSImage source coordinates are y-up; CGImage crop coordinates follow
    // the decoded raster's top-down row order.
    double pixelTop = floor((imageSize.height - sourceTop) * scaleY);
    double pixelBottom = ceil((imageSize.height - sourceBottom) * scaleY);
    pixelLeft = fmax(0.0, fmin(pixelLeft, (double)pixelWidth));
    pixelRight = fmax(pixelLeft, fmin(pixelRight, (double)pixelWidth));
    pixelTop = fmax(0.0, fmin(pixelTop, (double)pixelHeight));
    pixelBottom = fmax(pixelTop, fmin(pixelBottom, (double)pixelHeight));
    *pixelCrop = CGRectMake(pixelLeft, pixelTop,
                            pixelRight - pixelLeft, pixelBottom - pixelTop);
    return YES;
}

@implementation NSImage

+ (instancetype)imageNamed:(NSString *)name
{
    if (name == nil || name.length == 0)
        return nil;

    NSMutableDictionary *cache = PearsImageNamedCache();
    @synchronized ([NSImage class]) {
        NSImage *cached = [cache objectForKey:name];
        if (cached != nil)
            return cached;
    }

    NSBundle *mainBundle = [NSBundle mainBundle];
    NSBundle *classBundle = [NSBundle bundleForClass:self];
    NSMutableArray *searchedBundles = [[NSMutableArray alloc] init];
    NSImage *image = PearsImageNamedInBundle(self, name, mainBundle);
    if (mainBundle != nil)
        [searchedBundles addObject:mainBundle];
    if (image == nil && !PearsImageBundleWasSearched(searchedBundles, classBundle)) {
        image = PearsImageNamedInBundle(self, name, classBundle);
        [searchedBundles addObject:classBundle];
    }
    if (image == nil)
        image = PearsImageNamedInLoadedBundles(self, name, searchedBundles);
    if (image == nil)
        return nil;

    [image setName:name];
    @synchronized ([NSImage class]) {
        NSImage *cached = [cache objectForKey:name];
        if (cached == nil) {
            [cache setObject:image forKey:name];
        } else {
            image = cached;
        }
    }
    return image;
}

- (instancetype)initWithSize:(NSSize)size
{
    self = [super init];
    if (self != nil)
        self.size = size;
    return self;
}

- (instancetype)initWithContentsOfFile:(NSString *)path
{
    if (path == nil || path.length == 0)
        return nil;
    return [self initWithContentsOfURL:[NSURL fileURLWithPath:path]];
}

- (instancetype)initWithContentsOfURL:(NSURL *)url
{
    if (url == nil || !url.isFileURL)
        return nil;
    self = [super init];
    if (self == nil)
        return nil;

    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)url, NULL);
    if (source == NULL)
        return nil;
    // The open ImageIO implementation represents its source as an Objective-C
    // O2ImageSource. Transfer its +1 into ARC instead of calling the declared
    // but unimplemented CGImageSourceRelease symbol.
    __strong id sourceOwner = (__bridge_transfer id)source;
    int64_t width = 0;
    int64_t height = 0;
    if (!read_image_dimensions((__bridge CGImageSourceRef)sourceOwner,
                               &width, &height))
        return nil;

    CGImageRef decoded = CGImageSourceCreateImageAtIndex(
        (__bridge CGImageSourceRef)sourceOwner, 0, NULL);
    if (decoded == NULL)
        return nil;
    PearsCGImageRepresentation *representation =
        [[PearsCGImageRepresentation alloc] initWithCGImage:decoded];
    CGImageRelease(decoded);
    if (representation == nil || representation->image == NULL ||
        representation->pixelWidth != (size_t)width ||
        representation->pixelHeight != (size_t)height)
        return nil;
    _reps = (id<NSImageRepProvider>)representation;
    _size = NSMakeSize((double)width, (double)height);
    return self;
}

- (instancetype)initWithCGImage:(CGImageRef)image size:(NSSize)size
{
    if (image == NULL || !isfinite(size.width) || !isfinite(size.height) ||
        size.width < 0.0 || size.height < 0.0 ||
        !image_dimensions_are_supported((int64_t)CGImageGetWidth(image),
                                        (int64_t)CGImageGetHeight(image)))
        return nil;
    self = [super init];
    if (self == nil)
        return nil;
    _reps = (id<NSImageRepProvider>)[[PearsCGImageRepresentation alloc]
        initWithCGImage:image];
    if (_reps == nil)
        return nil;
    _size = size;
    _flags.sizeWasExplicitlySet = 1;
    return self;
}

- (NSString *)name { return _name; }

- (BOOL)setName:(NSString *)name
{
    _name = [name copy];
    return YES;
}

- (NSSize)size { return _size; }

- (void)setSize:(NSSize)size
{
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width < 0.0 || size.height < 0.0)
        return;
    _size = size;
    _flags.sizeWasExplicitlySet = 1;
}

- (NSColor *)backgroundColor { return _backgroundColor; }

- (void)setBackgroundColor:(NSColor *)color
{
    _backgroundColor = [color copy];
}

- (BOOL)isValid
{
    return isfinite(_size.width) && isfinite(_size.height) &&
           _size.width >= 0.0 && _size.height >= 0.0;
}

- (void)drawInRect:(NSRect)rect
          fromRect:(NSRect)fromRect
         operation:(NSCompositingOperation)operation
          fraction:(double)fraction
{
    if (!isfinite(fraction) || fraction <= 0.0 ||
        !isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0)
        return;

    NSGraphicsContext *graphics = [NSGraphicsContext currentContext];
    CGContextRef context = graphics.CGContext;
    if (context == NULL)
        return;

    CGBlendMode blendMode;
    if (!image_blend_mode(operation, &blendMode))
        return;

    double alpha = fraction > 1.0 ? 1.0 : fraction;
    CGContextSaveGState(context);
    CGContextSetAlpha(context, alpha);
    CGContextSetBlendMode(context, blendMode);
    if (_backgroundColor != nil) {
        [_backgroundColor setFill];
        NSRectFillUsingOperation(rect, operation);
    }

    PearsCGImageRepresentation *representation =
        (PearsCGImageRepresentation *)_reps;
    if (representation != nil && representation->image != NULL &&
        _size.width > 0.0 && _size.height > 0.0) {
        CGRect pixelCrop;
        NSRect croppedDestination;
        if (image_source_crop(fromRect, _size, representation->pixelWidth,
                              representation->pixelHeight, rect, &pixelCrop,
                              &croppedDestination)) {
            CGImageRef crop = CGImageCreateWithImageInRect(
                representation->image, pixelCrop);
            if (crop != NULL) {
                CGContextDrawImage(context,
                    CGRectMake(croppedDestination.origin.x,
                               croppedDestination.origin.y,
                               croppedDestination.size.width,
                               croppedDestination.size.height), crop);
                CGImageRelease(crop);
            }
        }
    } else if (_backgroundColor == nil) {
        CGContextRestoreGState(context);
        return;
    }
    CGContextRestoreGState(context);
}

@end
