// SPDX-License-Identifier: MIT
#import <AppKit/NSImage.h>
#import <AppKit/NSImageRep.h>
#import <AppKit/NSImageSymbolConfiguration.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSData.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSPasteboard.h>
#import <CoreGraphics/CGImageSource.h>
#import <CoreGraphics/CGImageProperties.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <CoreGraphics/CGDataProvider.h>
#import <CoreGraphics/CGPDFDocument.h>
#import <CoreGraphics/CGPDFPage.h>
#import <CoreFoundation/CFDictionary.h>
#import <CoreFoundation/CFNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

@interface NSString (PearsImagePathExtension)
- (NSString *)pathExtension;
- (NSString *)stringByDeletingPathExtension;
@end

@interface NSBundle (PearsImageCatalogDiscovery)
- (NSString *)bundlePath;
- (NSString *)pathForResource:(NSString *)name ofType:(NSString *)extension;
@end

enum {
    PearsImageMaximumDimension = 16384,
    PearsImageMaximumPixels = 64 * 1024 * 1024,
};

static NSMutableDictionary *PearsNamedImageCache;
static NSMutableDictionary *PearsRegisteredImages;
static NSMutableDictionary *PearsSymbolImageCache;
static char PearsImageFocusStateKey;
static char PearsImageSymbolMarkerKey;
static NSImage *image_catalog_named(Class imageClass, NSString *name,
                                    NSBundle *bundle);
static NSMutableDictionary *PearsImageNamedCache(void);
static NSMutableDictionary *PearsRegisteredImageTable(void);

static NSString *image_named_cache_key(Class imageClass, NSString *name)
{
    if (imageClass == Nil || name == nil)
        return nil;
    return [NSString stringWithFormat:@"%@\037%@", NSStringFromClass(imageClass),
                                      name];
}

static void image_invalidate_named_cache_entries(NSImage *image)
{
    if (image == nil)
        return;
    @synchronized ([NSImage class]) {
        NSMutableDictionary *cache = PearsImageNamedCache();
        for (id key in [cache allKeys])
            if ([cache objectForKey:key] == image)
                [cache removeObjectForKey:key];
        NSMutableDictionary *registered = PearsRegisteredImageTable();
        for (id key in [registered allKeys])
            if ([registered objectForKey:key] == image)
                [registered removeObjectForKey:key];
    }
}

static NSMutableDictionary *PearsImageNamedCache(void)
{
    @synchronized ([NSImage class]) {
        if (PearsNamedImageCache == nil)
            PearsNamedImageCache = [[NSMutableDictionary alloc] init];
        return PearsNamedImageCache;
    }
}

static NSMutableDictionary *PearsRegisteredImageTable(void)
{
    @synchronized ([NSImage class]) {
        if (PearsRegisteredImages == nil)
            PearsRegisteredImages = [[NSMutableDictionary alloc] init];
        return PearsRegisteredImages;
    }
}

static NSMutableDictionary *PearsImageSymbolCache(void)
{
    @synchronized ([NSImage class]) {
        if (PearsSymbolImageCache == nil)
            PearsSymbolImageCache = [[NSMutableDictionary alloc] init];
        return PearsSymbolImageCache;
    }
}

// TODO: Replace this compact local symbol drawer with CoreUI/SF Symbols when
// pearOS ships a compatible catalog provider.
static NSImage *image_local_symbol(Class imageClass, NSString *name, double pointSize,
                                   NSString *accessibilityDescription,
                                   double variableValue)
{
    if (name.length == 0)
        return nil;
    double logicalSize = isfinite(pointSize) && pointSize >= 8.0 &&
        pointSize <= 512.0 ? pointSize : 16.0;
    size_t pixels = (size_t)ceil(logicalSize * 2.0);
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    if (colorSpace == NULL)
        return nil;
    CGContextRef context = CGBitmapContextCreate(NULL, pixels, pixels, 8,
        pixels * 4, colorSpace,
        kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(colorSpace);
    if (context == NULL)
        return nil;
    CGContextScaleCTM(context, (CGFloat)pixels / 16.0,
                      (CGFloat)pixels / 16.0);
    CGContextSetShouldAntialias(context, true);
    CGContextSetLineWidth(context, 1.55);
    CGContextSetLineCap(context, kCGLineCapRound);
    CGContextSetLineJoin(context, kCGLineJoinRound);
    CGContextSetGrayStrokeColor(context, 0.0, 1.0);
    CGContextSetGrayFillColor(context, 0.0, 1.0);
    NSString *lower = [name lowercaseString];
    // Symbols are rendered as original geometric glyphs; each family gets a
    // recognizable bounded motif without importing protected symbol artwork.
    if ([lower containsString:@"gear"] || [lower containsString:@"settings"]) {
        CGContextStrokeEllipseInRect(context, CGRectMake(3, 3, 10, 10));
        CGContextStrokeEllipseInRect(context, CGRectMake(6, 6, 4, 4));
        for (int index = 0; index < 8; index++) {
            CGFloat angle = (CGFloat)index * (CGFloat)M_PI / 4.0;
            CGContextMoveToPoint(context, 8 + 5.0 * cos(angle),
                                 8 + 5.0 * sin(angle));
            CGContextAddLineToPoint(context, 8 + 6.6 * cos(angle),
                                    8 + 6.6 * sin(angle));
        }
        CGContextStrokePath(context);
    } else if ([lower containsString:@"chevron"] ||
               [lower containsString:@"arrow"]) {
        BOOL horizontal = [lower containsString:@"left"] ||
            [lower containsString:@"right"] || [lower containsString:@"arrow"];
        BOOL reverse = [lower containsString:@"left"] ||
            [lower containsString:@"down"];
        if (horizontal) {
            CGContextMoveToPoint(context, reverse ? 10 : 6, 3);
            CGContextAddLineToPoint(context, reverse ? 6 : 10, 8);
            CGContextAddLineToPoint(context, reverse ? 10 : 6, 13);
        } else {
            CGContextMoveToPoint(context, 3, reverse ? 10 : 6);
            CGContextAddLineToPoint(context, 8, reverse ? 6 : 10);
            CGContextAddLineToPoint(context, 13, reverse ? 10 : 6);
        }
        CGContextStrokePath(context);
    } else if ([lower containsString:@"plus"] ||
               [lower containsString:@"minus"] ||
               [lower containsString:@"xmark"] ||
               [lower containsString:@"checkmark"]) {
        CGContextMoveToPoint(context, 3, 8); CGContextAddLineToPoint(context, 13, 8);
        if ([lower containsString:@"plus"]) {
            CGContextMoveToPoint(context, 8, 3); CGContextAddLineToPoint(context, 8, 13);
        } else if ([lower containsString:@"xmark"]) {
            CGContextMoveToPoint(context, 4, 4); CGContextAddLineToPoint(context, 12, 12);
            CGContextMoveToPoint(context, 12, 4); CGContextAddLineToPoint(context, 4, 12);
        } else if ([lower containsString:@"checkmark"]) {
            CGContextMoveToPoint(context, 3, 8); CGContextAddLineToPoint(context, 6.5, 11.5);
            CGContextAddLineToPoint(context, 13, 4);
        }
        CGContextStrokePath(context);
    } else if ([lower containsString:@"folder"]) {
        CGContextMoveToPoint(context, 1.5, 4); CGContextAddLineToPoint(context, 6.5, 4);
        CGContextAddLineToPoint(context, 8, 5.5); CGContextAddLineToPoint(context, 14.5, 5.5);
        CGContextAddLineToPoint(context, 13, 13); CGContextAddLineToPoint(context, 2.5, 13);
        CGContextClosePath(context); CGContextStrokePath(context);
    } else if ([lower containsString:@"house"] || [lower containsString:@"home"]) {
        CGContextMoveToPoint(context, 2, 7); CGContextAddLineToPoint(context, 8, 2);
        CGContextAddLineToPoint(context, 14, 7); CGContextMoveToPoint(context, 4, 6);
        CGContextAddLineToPoint(context, 4, 14); CGContextAddLineToPoint(context, 12, 14);
        CGContextAddLineToPoint(context, 12, 6); CGContextStrokePath(context);
    } else if ([lower containsString:@"magnifying"] ||
               [lower containsString:@"search"]) {
        CGContextStrokeEllipseInRect(context, CGRectMake(2, 2, 9, 9));
        CGContextMoveToPoint(context, 9, 9); CGContextAddLineToPoint(context, 14, 14);
        CGContextStrokePath(context);
    } else if ([lower containsString:@"trash"]) {
        CGContextMoveToPoint(context, 3, 4); CGContextAddLineToPoint(context, 13, 4);
        CGContextMoveToPoint(context, 5, 4); CGContextAddLineToPoint(context, 5.5, 14);
        CGContextAddLineToPoint(context, 10.5, 14); CGContextAddLineToPoint(context, 11, 4);
        CGContextMoveToPoint(context, 6, 2); CGContextAddLineToPoint(context, 10, 2);
        CGContextStrokePath(context);
    } else if ([lower containsString:@"star"] || [lower containsString:@"heart"]) {
        if ([lower containsString:@"star"]) {
            for (int index = 0; index < 10; index++) {
                double angle = -M_PI_2 + index * M_PI / 5.0;
                double radius = index % 2 == 0 ? 6.5 : 2.8;
                CGPoint point = CGPointMake(8 + radius * cos(angle),
                                             8 + radius * sin(angle));
                if (index == 0) CGContextMoveToPoint(context, point.x, point.y);
                else CGContextAddLineToPoint(context, point.x, point.y);
            }
            CGContextClosePath(context);
        } else {
            CGContextMoveToPoint(context, 8, 13);
            CGContextAddCurveToPoint(context, 6, 11, 2, 8, 2, 5);
            CGContextAddCurveToPoint(context, 2, 2, 6, 2, 8, 5);
            CGContextAddCurveToPoint(context, 10, 2, 14, 2, 14, 5);
            CGContextAddCurveToPoint(context, 14, 8, 10, 11, 8, 13);
        }
        CGContextStrokePath(context);
    } else {
        // A common outline motif provides a useful fallback for additional
        // system names, including text/document and shape families.
    CGPathRef outline = CGPathCreateWithRoundedRect(CGRectMake(2, 2, 12, 12),
                                                     2, 2, NULL);
    CGContextAddPath(context, outline);
    CGPathRelease(outline);
        CGContextMoveToPoint(context, 5, 5); CGContextAddLineToPoint(context, 11, 5);
        CGContextMoveToPoint(context, 5, 8); CGContextAddLineToPoint(context, 11, 8);
        if (variableValue > 0.0) {
            CGContextMoveToPoint(context, 5, 11); CGContextAddLineToPoint(context, 8, 11);
        }
        CGContextStrokePath(context);
    }
    CGImageRef raster = CGBitmapContextCreateImage(context);
    CGContextRelease(context);
    if (raster == NULL)
        return nil;
    NSImage *image = [[imageClass alloc] initWithCGImage:raster
        size:NSMakeSize(logicalSize, logicalSize)];
    CGImageRelease(raster);
    if (image != nil) {
        [image setName:name];
        [image setAccessibilityDescription:accessibilityDescription ?: name];
    }
    return image;
}

static NSImage *PearsImageNamedInBundle(Class imageClass, NSString *name,
                                        NSBundle *bundle)
{
    if (bundle == nil)
        return nil;

    static NSString * const extensions[] = {
        @"png", @"pdf", @"tiff", @"tif", @"jpg", @"jpeg", @"gif", @"icns"
    };
    // NSBundle's resource lookup also consults asset catalogs on platforms
    // that provide a catalog-backed image resolver. Keep file lookup as the
    // portable fallback when the catalog lookup is unavailable.
    NSImage *catalogImage = image_catalog_named(imageClass, name, bundle);
    if (catalogImage != nil)
        return catalogImage;
    // Tahoe's named-image lookup accepts a resource name that already carries
    // its extension. NSBundle's name/type split otherwise treats the suffix as
    // part of the stem and misses that common spelling.
    NSString *path = [bundle pathForResource:name ofType:@""];
    NSString *extension = [name pathExtension];
    if (path == nil && extension.length > 0)
        path = [bundle pathForResource:[name stringByDeletingPathExtension]
                               ofType:extension];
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

static NSImage *image_catalog_named(Class imageClass, NSString *name,
                                    NSBundle *bundle)
{
    if (bundle == nil)
        return nil;

    // Prefer AppKit's own catalog resolver. Some platform builds expose the
    // icon-specific resolver separately from the general asset resolver.
    // CoreUI is optional on pearOS. When present, ask its catalog object to
    // resolve the asset by name; keep the catalog and image result owned by
    // ARC, and fall through cleanly when the private API is unavailable.
    NSString *catalogPath = [bundle pathForResource:@"Assets" ofType:@"car"];
    if (catalogPath == nil || catalogPath.length == 0)
        return nil;
    Class catalogClass = NSClassFromString(@"CUICatalog");
    if (catalogClass == Nil)
        return nil;
    NSURL *catalogURL = [NSURL fileURLWithPath:catalogPath];
    SEL initializer = NSSelectorFromString(@"initWithURL:");
    id catalog = [catalogClass alloc];
    if (![catalog respondsToSelector:initializer])
        return nil;
    catalog = ((id (*)(id, SEL, id))objc_msgSend)(catalog, initializer,
                                                  catalogURL);
    if (catalog == nil)
        return nil;
    static NSString * const catalogSelectors[] = {
        @"imageWithName:scaleFactor:deviceId:",
        @"imageWithName:scaleFactor:",
        @"imageWithName:"
    };
    for (NSUInteger index = 0;
         index < sizeof(catalogSelectors) / sizeof(catalogSelectors[0]);
         index++) {
        SEL selector = NSSelectorFromString(catalogSelectors[index]);
        if (![catalog respondsToSelector:selector])
            continue;
        id result = nil;
        if (index == 0)
            result = ((id (*)(id, SEL, id, double, id))objc_msgSend)(
                catalog, selector, name, 1.0, nil);
        else if (index == 1)
            result = ((id (*)(id, SEL, id, double))objc_msgSend)(
                catalog, selector, name, 1.0);
        else
            result = ((id (*)(id, SEL, id))objc_msgSend)(catalog, selector,
                                                         name);
        if ([result isKindOfClass:[NSImage class]])
            return result;
        // CoreUI variants return either a rendition wrapper or a CGImage
        // directly. Probe only the known object-returning accessors; a
        // non-image catalog result must not be mistaken for an NSImage.
        CGImageRef cgImage = NULL;
        if (result != nil) {
            if ([result respondsToSelector:@selector(CGImage)])
                cgImage = ((CGImageRef (*)(id, SEL))objc_msgSend)(
                    result, @selector(CGImage));
            else if ([result respondsToSelector:NSSelectorFromString(@"cgImage")])
                cgImage = ((CGImageRef (*)(id, SEL))objc_msgSend)(
                    result, NSSelectorFromString(@"cgImage"));
        }
        if (cgImage != NULL) {
            double scale = 1.0;
            SEL scaleSelector = NSSelectorFromString(@"scale");
            if ([result respondsToSelector:scaleSelector]) {
                double candidateScale = ((double (*)(id, SEL))objc_msgSend)(
                    result, scaleSelector);
                if (isfinite(candidateScale) && candidateScale > 0.0)
                    scale = candidateScale;
            }
            NSSize size = NSMakeSize((double)CGImageGetWidth(cgImage) / scale,
                                     (double)CGImageGetHeight(cgImage) / scale);
            NSImage *image = [[imageClass alloc] initWithCGImage:cgImage
                                                            size:size];
            if (image != nil)
                return image;
        }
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

    NSArray *orderedBundles = [(NSArray *)loadedBundles
        sortedArrayUsingComparator:^NSComparisonResult(id first, id second) {
            NSString *firstPath = [first respondsToSelector:
                NSSelectorFromString(@"bundlePath")] ?
                ((id (*)(id, SEL))objc_msgSend)(first,
                    NSSelectorFromString(@"bundlePath")) : @"";
            NSString *secondPath = [second respondsToSelector:
                NSSelectorFromString(@"bundlePath")] ?
                ((id (*)(id, SEL))objc_msgSend)(second,
                    NSSelectorFromString(@"bundlePath")) : @"";
            return [firstPath compare:secondPath];
        }];
    for (id candidate in orderedBundles) {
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
    NSArray *orderedFrameworks = [(NSArray *)loadedFrameworks
        sortedArrayUsingComparator:^NSComparisonResult(id first, id second) {
            NSString *firstPath = [first respondsToSelector:
                NSSelectorFromString(@"bundlePath")] ?
                ((id (*)(id, SEL))objc_msgSend)(first,
                    NSSelectorFromString(@"bundlePath")) : @"";
            NSString *secondPath = [second respondsToSelector:
                NSSelectorFromString(@"bundlePath")] ?
                ((id (*)(id, SEL))objc_msgSend)(second,
                    NSSelectorFromString(@"bundlePath")) : @"";
            return [firstPath compare:secondPath];
        }];
    for (id candidate in orderedFrameworks) {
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
    double resolutionScale;
}
- (instancetype)initWithCGImage:(CGImageRef)source;
- (NSSize)defaultSize;
@end

// Explicit private representation records keep vector/PDF providers distinct
// from raster reps without adding storage to NSImage's measured ABI.
typedef NS_ENUM(unsigned int, PearsImageRepresentationKind) {
    PearsImageRepresentationBitmap = 0,
    PearsImageRepresentationPDF = 1,
    PearsImageRepresentationVector = 2,
};

@interface PearsImageRepresentationModel : NSObject {
@public
    PearsImageRepresentationKind kind;
    id payload;
    NSSize logicalSize;
}
- (instancetype)initWithKind:(PearsImageRepresentationKind)representationKind
                     payload:(id)representationPayload
                        size:(NSSize)size;
- (NSSize)defaultSize;
- (NSSize)size;
- (void)drawInRect:(NSRect)rect fromRect:(NSRect)source
         operation:(NSCompositingOperation)operation fraction:(double)fraction;
@end

@implementation PearsImageRepresentationModel
- (instancetype)initWithKind:(PearsImageRepresentationKind)representationKind
                     payload:(id)representationPayload
                        size:(NSSize)size
{
    self = [super init];
    if (self != nil) {
        kind = representationKind;
        payload = representationPayload;
        logicalSize = size;
    }
    return self;
}
- (NSSize)defaultSize { return logicalSize; }
- (NSSize)size { return logicalSize; }
- (void)drawInRect:(NSRect)rect fromRect:(NSRect)source
         operation:(NSCompositingOperation)operation fraction:(double)fraction
{
    SEL drawSelector = NSSelectorFromString(
        @"drawInRect:fromRect:operation:fraction:");
    if ([payload respondsToSelector:drawSelector])
        ((void (*)(id, SEL, NSRect, NSRect, NSCompositingOperation, double))
            objc_msgSend)(payload, drawSelector, rect, source, operation, fraction);
    else if ([payload respondsToSelector:@selector(drawInRect:)])
        ((BOOL (*)(id, SEL, NSRect))objc_msgSend)(payload,
            @selector(drawInRect:), rect);
}
@end

@interface PearsImageFocusState : NSObject
@property (nonatomic) CGContextRef bitmapContext;
@property (nonatomic, strong) NSGraphicsContext *priorContext;
@end

@interface PearsPDFPagePayload : NSObject {
    CGPDFDocumentRef _document;
    size_t _pageNumber;
    CGRect _box;
}
- (instancetype)initWithDocument:(CGPDFDocumentRef)document
                       pageNumber:(size_t)pageNumber;
- (void)drawInRect:(NSRect)rect fromRect:(NSRect)source
         operation:(NSCompositingOperation)operation fraction:(double)fraction;
@end

@implementation PearsPDFPagePayload
- (instancetype)initWithDocument:(CGPDFDocumentRef)document
                       pageNumber:(size_t)pageNumber
{
    self = [super init];
    if (self != nil) {
        _document = CGPDFDocumentRetain(document);
        _pageNumber = pageNumber;
        CGPDFPageRef page = CGPDFDocumentGetPage(_document, pageNumber);
        _box = page == NULL ? CGRectZero :
            CGPDFPageGetBoxRect(page, kCGPDFCropBox);
        if (!isfinite(_box.origin.x) || !isfinite(_box.origin.y) ||
            !isfinite(_box.size.width) || !isfinite(_box.size.height) ||
            _box.size.width <= 0.0 || _box.size.height <= 0.0)
            _box = page == NULL ? CGRectZero :
                CGPDFPageGetBoxRect(page, kCGPDFMediaBox);
    }
    return self;
}
- (void)dealloc
{
    if (_document != NULL)
        CGPDFDocumentRelease(_document);
}
- (void)drawInRect:(NSRect)rect fromRect:(NSRect)source
         operation:(NSCompositingOperation)operation fraction:(double)fraction
{
    (void)operation;
    if (_document == NULL || _box.size.width <= 0.0 ||
        _box.size.height <= 0.0 || rect.size.width <= 0.0 ||
        rect.size.height <= 0.0 || !isfinite(fraction) || fraction <= 0.0)
        return;
    NSGraphicsContext *graphics = [NSGraphicsContext currentContext];
    CGContextRef context = graphics.CGContext;
    CGPDFPageRef page = CGPDFDocumentGetPage(_document, _pageNumber);
    if (context == NULL || page == NULL)
        return;
    CGRect sourceBox = _box;
    if (!(source.origin.x == 0.0 && source.origin.y == 0.0 &&
          source.size.width == 0.0 && source.size.height == 0.0)) {
        if (!isfinite(source.origin.x) || !isfinite(source.origin.y) ||
            !isfinite(source.size.width) || !isfinite(source.size.height) ||
            source.size.width <= 0.0 || source.size.height <= 0.0)
            return;
        sourceBox = CGRectMake(_box.origin.x + source.origin.x,
            _box.origin.y + _box.size.height - source.origin.y -
                source.size.height, source.size.width, source.size.height);
    }
    CGRect target = CGRectMake(rect.origin.x, rect.origin.y,
                               rect.size.width, rect.size.height);
    CGAffineTransform transform = CGPDFPageGetDrawingTransform(
        page, kCGPDFCropBox, target, 0, true);
    CGContextSaveGState(context);
    CGContextSetAlpha(context, fmin(fraction, 1.0));
    CGContextConcatCTM(context, transform);
    CGContextClipToRect(context, sourceBox);
    CGContextDrawPDFPage(context, page);
    CGContextRestoreGState(context);
}
@end

@implementation PearsImageFocusState
- (void)dealloc
{
    if (_bitmapContext != NULL)
        CGContextRelease(_bitmapContext);
}
@end

@implementation PearsCGImageRepresentation
- (instancetype)initWithCGImage:(CGImageRef)source
{
    self = [super init];
    if (self != nil && source != NULL) {
        image = CGImageRetain(source);
        pixelWidth = CGImageGetWidth(source);
        pixelHeight = CGImageGetHeight(source);
        resolutionScale = 1.0;
    }
    return self;
}

- (void)dealloc
{
    if (image != NULL)
        CGImageRelease(image);
}

- (NSSize)defaultSize
{
    if (!isfinite(resolutionScale) || resolutionScale <= 0.0)
        return NSZeroSize;
    return NSMakeSize((double)pixelWidth / resolutionScale,
                      (double)pixelHeight / resolutionScale);
}
@end

static BOOL read_image_dimensions(CGImageSourceRef source, int64_t *width,
                                  int64_t *height);

static PearsCGImageRepresentation *image_representation_from_url(
    NSURL *url, int64_t *width, int64_t *height)
{
    if (url == nil || !url.isFileURL)
        return nil;
    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)url,
                                                         NULL);
    if (source == NULL)
        return nil;
    // Open ImageIO returns an Objective-C backed source; transfer ownership
    // into ARC instead of calling the unavailable CGImageSourceRelease stub.
    __strong id sourceOwner = (__bridge_transfer id)source;
    int64_t decodedWidth = 0;
    int64_t decodedHeight = 0;
    if (!read_image_dimensions((__bridge CGImageSourceRef)sourceOwner,
                               &decodedWidth, &decodedHeight))
        return nil;
    CGImageRef decoded = CGImageSourceCreateImageAtIndex(
        (__bridge CGImageSourceRef)sourceOwner, 0, NULL);
    if (decoded == NULL)
        return nil;
    PearsCGImageRepresentation *representation =
        [[PearsCGImageRepresentation alloc] initWithCGImage:decoded];
    CGImageRelease(decoded);
    if (representation == nil || representation->image == NULL ||
        representation->pixelWidth != (size_t)decodedWidth ||
        representation->pixelHeight != (size_t)decodedHeight)
        return nil;
    if (width != NULL)
        *width = decodedWidth;
    if (height != NULL)
        *height = decodedHeight;
    return representation;
}

static NSArray *image_representations_from_data(NSData *data,
                                                 NSSize *logicalSize)
{
    if (data == nil || data.length == 0)
        return nil;
    CGImageSourceRef source = CGImageSourceCreateWithData(
        (__bridge CFDataRef)data, NULL);
    if (source == NULL)
        return nil;
    __strong id sourceOwner = (__bridge_transfer id)source;
    int64_t width = 0;
    int64_t height = 0;
    CGImageSourceRef ownedSource = (__bridge CGImageSourceRef)sourceOwner;
    if (!read_image_dimensions(ownedSource, &width, &height))
        return nil;
    NSMutableArray *frames = [[NSMutableArray alloc] init];
    size_t frameCount = CGImageSourceGetCount(ownedSource);
    for (size_t index = 0; index < frameCount; index++) {
        CGImageRef decoded = CGImageSourceCreateImageAtIndex(ownedSource,
                                                              index, NULL);
        if (decoded == NULL)
            continue;
        PearsCGImageRepresentation *representation =
            [[PearsCGImageRepresentation alloc] initWithCGImage:decoded];
        CGImageRelease(decoded);
        if (representation != nil && representation->image != NULL)
            [frames addObject:representation];
    }
    if (frames.count == 0)
        return nil;
    if (logicalSize != NULL)
        *logicalSize = NSMakeSize((double)width, (double)height);
    return [frames copy];
}

static NSURL *image_resolution_variant_url(NSURL *url, unsigned int scale)
{
    if (url == nil || scale < 2 || scale > 3)
        return nil;
    NSString *fileName = url.lastPathComponent;
    NSString *extension = url.pathExtension;
    if (fileName.length == 0)
        return nil;
    NSUInteger suffixLength = extension.length + (extension.length > 0 ? 1 : 0);
    if (suffixLength >= fileName.length)
        return nil;
    NSString *stem = [fileName substringToIndex:fileName.length - suffixLength];
    NSString *variant = [stem stringByAppendingString:
        (scale == 2 ? @"@2x" : @"@3x")];
    if (extension.length > 0)
        variant = [[variant stringByAppendingString:@"."]
            stringByAppendingString:extension];
    NSURL *directory = [url URLByDeletingLastPathComponent];
    return [directory URLByAppendingPathComponent:variant];
}

static NSArray *image_representations_from_url(NSURL *url, NSSize *logicalSize)
{
    int64_t baseWidth = 0;
    int64_t baseHeight = 0;
    PearsCGImageRepresentation *base = image_representation_from_url(
        url, &baseWidth, &baseHeight);
    if (base == nil)
        return nil;
    base->resolutionScale = 1.0;
    NSMutableArray *representations = [[NSMutableArray alloc] init];
    [representations addObject:base];

    for (unsigned int scale = 2; scale <= 3; scale++) {
        int64_t variantWidth = 0;
        int64_t variantHeight = 0;
        PearsCGImageRepresentation *variant = image_representation_from_url(
            image_resolution_variant_url(url, scale),
            &variantWidth, &variantHeight);
        if (variant == nil)
            continue;
        // Only add a sibling that describes the same logical image. A stray
        // similarly named file must not change NSImage.size or crop mapping.
        if (variantWidth != baseWidth * scale ||
            variantHeight != baseHeight * scale) {
            continue;
        }
        variant->resolutionScale = (double)scale;
        [representations addObject:variant];
    }

    if (logicalSize != NULL)
        *logicalSize = NSMakeSize((double)baseWidth, (double)baseHeight);
    return [representations copy];
}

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

static PearsCGImageRepresentation *image_representation_for_draw(
    id provider, CGContextRef context, NSRect destination, NSRect source,
    NSSize logicalSize)
{
    if (provider == nil)
        return nil;
    if (![provider isKindOfClass:[NSArray class]])
        return [provider isKindOfClass:[PearsCGImageRepresentation class]] ?
            (PearsCGImageRepresentation *)provider : nil;
    NSArray *representations = provider;
    if (representations.count == 0)
        return nil;

    CGAffineTransform transform = context != NULL ? CGContextGetCTM(context) :
        CGAffineTransformIdentity;
    double xBackingScale = hypot(transform.a, transform.b);
    double yBackingScale = hypot(transform.c, transform.d);
    BOOL fullImage = source.origin.x == 0.0 && source.origin.y == 0.0 &&
                     source.size.width == 0.0 && source.size.height == 0.0;
    double sourceWidth = fullImage ? logicalSize.width : source.size.width;
    double sourceHeight = fullImage ? logicalSize.height : source.size.height;
    double requiredScale = 1.0;
    if (isfinite(sourceWidth) && sourceWidth > 0.0)
        requiredScale = fmax(requiredScale,
            destination.size.width * xBackingScale / sourceWidth);
    if (isfinite(sourceHeight) && sourceHeight > 0.0)
        requiredScale = fmax(requiredScale,
            destination.size.height * yBackingScale / sourceHeight);

    PearsCGImageRepresentation *adequate = nil;
    PearsCGImageRepresentation *largest = nil;
    for (id candidate in representations) {
        if (![candidate isKindOfClass:[PearsCGImageRepresentation class]])
            continue;
        PearsCGImageRepresentation *representation = candidate;
        if (representation->image == NULL ||
            !isfinite(representation->resolutionScale) ||
            representation->resolutionScale <= 0.0)
            continue;
        if (largest == nil || representation->resolutionScale >
                               largest->resolutionScale)
            largest = representation;
        if (representation->resolutionScale >= requiredScale &&
            (adequate == nil || representation->resolutionScale <
                                adequate->resolutionScale))
            adequate = representation;
    }
    return adequate ?: largest;
}

static NSSize image_default_size_from_provider(id provider)
{
    if (provider == nil)
        return NSZeroSize;
    SEL defaultSizeSelector = @selector(defaultSize);
    if (![provider isKindOfClass:[NSArray class]]) {
        if (![provider respondsToSelector:defaultSizeSelector])
            return NSZeroSize;
        return ((NSSize (*)(id, SEL))objc_msgSend)(provider,
                                                    defaultSizeSelector);
    }

    for (id representation in (NSArray *)provider) {
        if (![representation respondsToSelector:defaultSizeSelector])
            continue;
        NSSize size = ((NSSize (*)(id, SEL))objc_msgSend)(
            representation, defaultSizeSelector);
        if (isfinite(size.width) && isfinite(size.height) &&
            size.width > 0.0 && size.height > 0.0)
            return size;
    }
    return NSZeroSize;
}

static NSSize image_representation_size_hint(NSDictionary *hints)
{
    if (hints == nil)
        return NSZeroSize;
    id value = [hints objectForKey:@"NSImageHintRepSize"];
    SEL sizeValueSelector = @selector(sizeValue);
    if (value == nil || ![value respondsToSelector:sizeValueSelector])
        return NSZeroSize;
    NSSize size = ((NSSize (*)(id, SEL))objc_msgSend)(value, sizeValueSelector);
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width <= 0.0 || size.height <= 0.0)
        return NSZeroSize;
    return size;
}

static double image_representation_pixel_count(id representation,
                                                SEL selector)
{
    if (![representation respondsToSelector:selector])
        return 0.0;
    NSInteger count = ((NSInteger (*)(id, SEL))objc_msgSend)(representation,
                                                              selector);
    return count > 0 ? (double)count : 0.0;
}

static id image_select_opaque_representation(NSArray *representations,
                                             NSRect destination,
                                             NSSize logicalSize,
                                             NSSize hintedSize)
{
    id best = nil;
    double bestScore = HUGE_VAL;
    for (id candidate in representations) {
        if ([candidate isKindOfClass:[PearsCGImageRepresentation class]])
            continue;
        NSSize candidateSize = NSZeroSize;
        SEL sizeSelector = @selector(size);
        if ([candidate respondsToSelector:sizeSelector])
            candidateSize = ((NSSize (*)(id, SEL))objc_msgSend)(candidate,
                                                                 sizeSelector);
        if (!isfinite(candidateSize.width) || !isfinite(candidateSize.height) ||
            candidateSize.width <= 0.0 || candidateSize.height <= 0.0)
            candidateSize = logicalSize;
        if (candidateSize.width <= 0.0 || candidateSize.height <= 0.0)
            return candidate;

        double pixelWidth = image_representation_pixel_count(
            candidate, @selector(pixelsWide));
        double pixelHeight = image_representation_pixel_count(
            candidate, @selector(pixelsHigh));
        double scaleX = pixelWidth > 0.0 ? pixelWidth / candidateSize.width : 1.0;
        double scaleY = pixelHeight > 0.0 ? pixelHeight / candidateSize.height : 1.0;
        NSSize target = hintedSize.width > 0.0 ? hintedSize : destination.size;
        if (target.width <= 0.0 || target.height <= 0.0)
            target = candidateSize;
        double neededX = target.width / candidateSize.width;
        double neededY = target.height / candidateSize.height;
        double score = fabs(log(fmax(scaleX / neededX, 1e-12))) +
                       fabs(log(fmax(scaleY / neededY, 1e-12)));
        if (score < bestScore) {
            best = candidate;
            bestScore = score;
        }
    }
    return best;
}

static NSArray *image_pdf_representations(NSData *data, NSSize *logicalSize)
{
    if (data == nil || data.length == 0)
        return nil;
    CGDataProviderRef provider = CGDataProviderCreateWithCFData(
        (__bridge CFDataRef)data);
    if (provider == NULL)
        return nil;
    CGPDFDocumentRef document = CGPDFDocumentCreateWithProvider(provider);
    CGDataProviderRelease(provider);
    if (document == NULL)
        return nil;
    size_t pageCount = CGPDFDocumentGetNumberOfPages(document);
    NSMutableArray *pages = [[NSMutableArray alloc] init];
    NSSize firstSize = NSZeroSize;
    for (size_t index = 1; index <= pageCount; index++) {
        CGPDFPageRef page = CGPDFDocumentGetPage(document, index);
        if (page == NULL)
            continue;
        CGRect box = CGPDFPageGetBoxRect(page, kCGPDFCropBox);
        if (!isfinite(box.size.width) || !isfinite(box.size.height) ||
            box.size.width <= 0.0 || box.size.height <= 0.0)
            box = CGPDFPageGetBoxRect(page, kCGPDFMediaBox);
        if (!isfinite(box.size.width) || !isfinite(box.size.height) ||
            box.size.width <= 0.0 || box.size.height <= 0.0)
            continue;
        PearsPDFPagePayload *payload = [[PearsPDFPagePayload alloc]
            initWithDocument:document pageNumber:index];
        PearsImageRepresentationModel *representation =
            [[PearsImageRepresentationModel alloc]
                initWithKind:PearsImageRepresentationPDF payload:payload
                size:NSMakeSize(box.size.width, box.size.height)];
        [pages addObject:representation];
        if (pages.count == 1)
            firstSize = representation->logicalSize;
    }
    CGPDFDocumentRelease(document);
    if (pages.count == 0)
        return nil;
    if (logicalSize != NULL)
        *logicalSize = firstSize;
    return [pages copy];
}

static BOOL image_representation_matches_color_space(
    PearsCGImageRepresentation *representation, id colorSpaceHint)
{
    if (colorSpaceHint == nil)
        return NO;
    SEL colorSpaceSelector = @selector(colorSpace);
    if (![colorSpaceHint respondsToSelector:colorSpaceSelector])
        return NO;
    CGColorSpaceRef requested = ((CGColorSpaceRef (*)(id, SEL))objc_msgSend)(
        colorSpaceHint, colorSpaceSelector);
    if (requested == NULL || representation == nil ||
        representation->image == NULL)
        return NO;
    CGColorSpaceRef actual = CGImageGetColorSpace(representation->image);
    return actual != NULL && CFEqual(actual, requested);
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

// Private cursor bridge: return an owned raster selected using the same
// resolution policy as drawing. The caller releases the returned image.
- (CGImageRef)pearsCGImageForCursor
{
    @synchronized (self) {
        PearsCGImageRepresentation *representation =
            image_representation_for_draw((id)_reps, NULL, NSZeroRect,
                                          NSZeroRect, self.size);
        return representation != nil && representation->image != NULL ?
            CGImageRetain(representation->image) : NULL;
    }
}

+ (instancetype)imageWithSymbolName:(NSString *)name bundle:(NSBundle *)bundle
{
    return [self imageWithSymbolName:name bundle:bundle variableValue:0.0
        accessibilityDescription:nil];
}

+ (instancetype)imageWithSymbolName:(NSString *)name
{
    return [self imageWithSymbolName:name bundle:nil];
}

+ (instancetype)imageWithSymbolName:(NSString *)name
             accessibilityDescription:(NSString *)description
{
    return [self imageWithSymbolName:name bundle:nil variableValue:0.0
        accessibilityDescription:description];
}

+ (instancetype)imageWithSymbolName:(NSString *)name
                              bundle:(NSBundle *)bundle
            accessibilityDescription:(NSString *)description
{
    return [self imageWithSymbolName:name bundle:bundle variableValue:0.0
        accessibilityDescription:description];
}

+ (instancetype)imageWithSymbolName:(NSString *)name variableValue:(double)value
{
    return [self imageWithSymbolName:name bundle:nil variableValue:value
        accessibilityDescription:nil];
}

+ (instancetype)imageWithSymbolName:(NSString *)name
                       variableValue:(double)value
            accessibilityDescription:(NSString *)description
{
    return [self imageWithSymbolName:name bundle:nil variableValue:value
        accessibilityDescription:description];
}

+ (instancetype)imageWithSymbolName:(NSString *)name bundle:(NSBundle *)bundle
                       variableValue:(double)value
{
    return [self imageWithSymbolName:name bundle:bundle variableValue:value
        accessibilityDescription:nil];
}

+ (instancetype)imageWithSymbolName:(NSString *)name bundle:(NSBundle *)bundle
                       variableValue:(double)value
            accessibilityDescription:(NSString *)description
{
    if (name.length == 0)
        return nil;
    NSBundle *sourceBundle = bundle ?: [NSBundle mainBundle];
    NSImage *catalogImage = image_catalog_named(self, name, sourceBundle);
    if (catalogImage == nil) {
        SEL iconProvider = NSSelectorFromString(
            @"_catalogIconImageWithName:bundle:");
        if ([self respondsToSelector:iconProvider])
            catalogImage = ((id (*)(id, SEL, id, id))objc_msgSend)(
                self, iconProvider, name, sourceBundle);
    }
    if (catalogImage != nil)
        return catalogImage;
    // System symbols are resolved by the platform symbol provider when
    // available; this keeps private symbol APIs optional on pearOS.
    // Compatibility image names are resolved separately by Tahoe; this
    // fallback also gives platforms with partial symbol providers a chance.
    SEL compatibility = NSSelectorFromString(@"_symbolCompatibilityImageNamed:");
    NSImage *compatible = [self respondsToSelector:compatibility] ?
        ((id (*)(id, SEL, id))objc_msgSend)(self, compatibility, name) : nil;
    if (compatible != nil)
        return compatible;
    NSImage *fallbackImage = image_local_symbol(self, name, 16.0,
                                                 description, value);
    if (fallbackImage != nil)
        objc_setAssociatedObject(fallbackImage, &PearsImageSymbolMarkerKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return fallbackImage;
}

+ (instancetype)imageWithSystemSymbolName:(NSString *)name
{
    return [self imageWithSystemSymbolName:name variableValue:0.0
        accessibilityDescription:nil];
}

+ (instancetype)imageWithSystemSymbolName:(NSString *)name
             accessibilityDescription:(NSString *)description
{
    return [self imageWithSystemSymbolName:name variableValue:0.0
        accessibilityDescription:description];
}

+ (instancetype)imageWithSystemSymbolName:(NSString *)name variableValue:(double)value
{
    return [self imageWithSystemSymbolName:name variableValue:value
        accessibilityDescription:nil];
}

+ (instancetype)imageWithSystemSymbolName:(NSString *)name
                             variableValue:(double)value
                  accessibilityDescription:(NSString *)description
{
    if (name.length == 0)
        return nil;
    NSString *cacheKey = [NSString stringWithFormat:@"%@\037%.5g\037%@",
        name, value, description ?: @""];
    @synchronized ([NSImage class]) {
        NSImage *cached = [PearsImageSymbolCache() objectForKey:cacheKey];
        if (cached != nil)
            return cached;
    }
    NSImage *image = nil;
    if (image == nil)
        image = image_local_symbol(self, name, 16.0, description, value);
    if (image != nil) {
        [image setAccessibilityDescription:description ?: name];
        [image setName:name];
        objc_setAssociatedObject(image, &PearsImageSymbolMarkerKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (image != nil) {
        @synchronized ([NSImage class]) {
            NSMutableDictionary *cache = PearsImageSymbolCache();
            [cache setObject:image forKey:cacheKey];
            while (cache.count > 256)
                [cache removeObjectForKey:[[cache allKeys] firstObject]];
        }
    }
    return image;
}

+ (instancetype)_imageWithSymbolName:(NSString *)name bundle:(NSBundle *)bundle
                        variableValue:(double)value
             accessibilityDescription:(NSString *)description
{
    NSImage *image = [self imageWithSymbolName:name bundle:bundle
        variableValue:value accessibilityDescription:description];
    return image;
}

+ (instancetype)_imageWithSystemSymbolName:(NSString *)name
                              variableValue:(double)value
                   accessibilityDescription:(NSString *)description
                       allowPrivateLookup:(BOOL)allowPrivateLookup
{
    (void)allowPrivateLookup;
    return [self imageWithSystemSymbolName:name variableValue:value
        accessibilityDescription:description];
}

+ (instancetype)_imageWithSystemSymbolName:(NSString *)name
{
    return [self imageWithSystemSymbolName:name];
}

+ (instancetype)_symbolCompatibilityImageNamed:(NSString *)name
{
    NSImage *image = image_local_symbol(self, name, 16.0, name, 0.0);
    if (image != nil)
        objc_setAssociatedObject(image, &PearsImageSymbolMarkerKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return image;
}

+ (instancetype)_catalogImageWithName:(NSString *)name bundle:(NSBundle *)bundle
{
    return image_catalog_named(self, name, bundle);
}

+ (instancetype)_catalogIconImageWithName:(NSString *)name bundle:(NSBundle *)bundle
{
    return image_catalog_named(self, name, bundle);
}

+ (instancetype)_imageNamed:(NSString *)name { return [self imageNamed:name]; }
+ (instancetype)_mainBundleImageNamed:(NSString *)name
{
    return PearsImageNamedInBundle(self, name, [NSBundle mainBundle]);
}
+ (instancetype)_kitBundleImageNamed:(NSString *)name
{
    return PearsImageNamedInBundle(self, name, [NSBundle bundleForClass:self]);
}
+ (instancetype)_systemIconImageNamed:(NSString *)name
{
    (void)name;
    return nil;
}
+ (instancetype)_systemImageNamed:(NSString *)name
{
    (void)name;
    return nil;
}

+ (instancetype)imageNamed:(NSString *)name
{
    if (name == nil || name.length == 0)
        return nil;

    NSString *cacheKey = image_named_cache_key(self, name);
    NSMutableDictionary *cache = PearsImageNamedCache();
    @synchronized ([NSImage class]) {
        NSImage *cached = [cache objectForKey:cacheKey];
        if (cached != nil)
            return cached;
        NSImage *registered =
            [PearsRegisteredImageTable() objectForKey:cacheKey];
        if (registered != nil) {
            [cache setObject:registered forKey:cacheKey];
            return registered;
        }
    }

    NSBundle *mainBundle = [NSBundle mainBundle];
    NSBundle *classBundle = [NSBundle bundleForClass:self];
    // AppKit's framework assets are not necessarily present in the app bundle.
    // Consult Tahoe's framework/system providers before enumerating bundles.
    for (NSString *providerName in @[@"_mainBundleImageNamed:",
                                     @"_kitBundleImageNamed:",
                                     @"_systemIconImageNamed:",
                                     @"_systemImageNamed:"]) {
        SEL provider = NSSelectorFromString(providerName);
        if (![self respondsToSelector:provider])
            continue;
        NSImage *provided = ((id (*)(id, SEL, id))objc_msgSend)(self, provider,
                                                               name);
        if (provided != nil) {
            [provided setName:name];
            @synchronized ([NSImage class]) {
                NSImage *cached = [cache objectForKey:cacheKey];
                if (cached == nil)
                    [cache setObject:provided forKey:cacheKey];
                else
                    provided = cached;
            }
            return provided;
        }
    }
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
        NSImage *cached = [cache objectForKey:cacheKey];
        if (cached == nil) {
            [cache setObject:image forKey:cacheKey];
        } else {
            image = cached;
        }
    }
    return image;
}

+ (void)registerImage:(NSImage *)image forName:(NSString *)name
{
    if (image == nil || name == nil || name.length == 0)
        return;
    [image setName:name];
    NSString *cacheKey = image_named_cache_key(self, name);
    NSMutableDictionary *registered = PearsRegisteredImageTable();
    NSMutableDictionary *cache = PearsImageNamedCache();
    @synchronized ([NSImage class]) {
        [registered setObject:image forKey:cacheKey];
        [cache setObject:image forKey:cacheKey];
    }
}

+ (void)unregisterImageForName:(NSString *)name
{
    if (name == nil || name.length == 0)
        return;
    NSString *cacheKey = image_named_cache_key(self, name);
    @synchronized ([NSImage class]) {
        [PearsRegisteredImageTable() removeObjectForKey:cacheKey];
        [PearsImageNamedCache() removeObjectForKey:cacheKey];
    }
}

+ (instancetype)_accessibilityImageName:(NSString *)name
{
    return [self imageNamed:name];
}

- (instancetype)initWithSize:(NSSize)size
{
    self = [super init];
    if (self != nil)
        self.size = size;
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    if (coder == nil)
        return nil;
    self = [super init];
    if (self == nil)
        return nil;
    if ([coder respondsToSelector:NSSelectorFromString(@"decodeObjectForKey:")]) {
        id name = [coder decodeObjectForKey:@"NSName"];
        id reps = [coder decodeObjectForKey:@"NSReps"];
        id background = [coder decodeObjectForKey:@"NSBackgroundColor"];
        id tint = [coder decodeObjectForKey:@"NSTintColor"];
        id description = [coder decodeObjectForKey:@"NSAccessibilityDescription"];
        id configuration = [coder decodeObjectForKey:@"NSImageSymbolConfiguration"];
        if ([name isKindOfClass:[NSString class]])
            _name = [name copy];
        SEL decodeDouble = NSSelectorFromString(@"decodeDoubleForKey:");
        if ([coder respondsToSelector:decodeDouble]) {
            _size.width = ((double (*)(id, SEL, id))objc_msgSend)(
                coder, decodeDouble, @"NSWidth");
            _size.height = ((double (*)(id, SEL, id))objc_msgSend)(
                coder, decodeDouble, @"NSHeight");
        }
        if ([reps isKindOfClass:[NSArray class]])
            _reps = (id<NSImageRepProvider>)[reps copy];
        if ([background isKindOfClass:[NSColor class]])
            _backgroundColor = [background copy];
        if ([tint isKindOfClass:[NSColor class]])
            _tintColor = [tint copy];
        if ([description isKindOfClass:[NSString class]])
            _accessibilityDescriptionBacking = [description copy];
        if ([configuration isKindOfClass:[NSImageSymbolConfiguration class]])
            _configuration = [configuration copy];
        if (_configuration != nil && _name != nil)
            objc_setAssociatedObject(self, &PearsImageSymbolMarkerKey, @YES,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        _flags.sizeWasExplicitlySet = _size.width > 0.0 && _size.height > 0.0;
        SEL decodeBool = NSSelectorFromString(@"decodeBoolForKey:");
        SEL decodeInteger = NSSelectorFromString(@"decodeIntegerForKey:");
        _flags.isTemplate = [coder respondsToSelector:decodeBool] &&
            ((BOOL (*)(id, SEL, id))objc_msgSend)(coder, decodeBool,
                                                  @"NSTemplate") ? 1U : 0U;
        NSInteger mode = [coder respondsToSelector:decodeInteger] ?
            ((NSInteger (*)(id, SEL, id))objc_msgSend)(
                coder, decodeInteger, @"NSCacheMode") : 0;
        _flags.cacheMode = mode >= 0 && mode <= 2 ? (unsigned int)mode : 0;
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    if (coder == nil)
        return;
    SEL encodeObject = NSSelectorFromString(@"encodeObject:forKey:");
    if ([coder respondsToSelector:encodeObject]) {
        ((void (*)(id, SEL, id, id))objc_msgSend)(coder, encodeObject, _name,
                                                   @"NSName");
        ((void (*)(id, SEL, id, id))objc_msgSend)(coder, encodeObject,
            self.representations, @"NSReps");
        ((void (*)(id, SEL, id, id))objc_msgSend)(coder, encodeObject,
            _backgroundColor, @"NSBackgroundColor");
        ((void (*)(id, SEL, id, id))objc_msgSend)(coder, encodeObject,
            _tintColor, @"NSTintColor");
        ((void (*)(id, SEL, id, id))objc_msgSend)(coder, encodeObject,
            _accessibilityDescriptionBacking, @"NSAccessibilityDescription");
        ((void (*)(id, SEL, id, id))objc_msgSend)(coder, encodeObject,
            _configuration, @"NSImageSymbolConfiguration");
        SEL encodeDouble = NSSelectorFromString(@"encodeDouble:forKey:");
        if ([coder respondsToSelector:encodeDouble]) {
            ((void (*)(id, SEL, double, id))objc_msgSend)(
                coder, encodeDouble, self.size.width, @"NSWidth");
            ((void (*)(id, SEL, double, id))objc_msgSend)(
                coder, encodeDouble, self.size.height, @"NSHeight");
        }
    }
    SEL encodeBool = NSSelectorFromString(@"encodeBool:forKey:");
    if ([coder respondsToSelector:encodeBool])
        ((void (*)(id, SEL, BOOL, id))objc_msgSend)(coder, encodeBool,
                                                    self.isTemplate,
                                                    @"NSTemplate");
    SEL encodeInteger = NSSelectorFromString(@"encodeInteger:forKey:");
    if ([coder respondsToSelector:encodeInteger])
        ((void (*)(id, SEL, NSInteger, id))objc_msgSend)(coder, encodeInteger,
            (NSInteger)self.cacheMode, @"NSCacheMode");
}

- (instancetype)initWithContentsOfFile:(NSString *)path
{
    if (path == nil || path.length == 0)
        return nil;
    return [self initWithContentsOfURL:[NSURL fileURLWithPath:path]];
}

- (instancetype)initWithData:(NSData *)data
{
    if (data == nil || data.length == 0)
        return nil;
    self = [super init];
    if (self == nil)
        return nil;
    NSSize logicalSize = NSZeroSize;
    NSArray *representations = image_pdf_representations(data, &logicalSize);
    if (representations.count == 0) {
        representations = [NSBitmapImageRep imageRepsWithData:data];
        NSBitmapImageRep *first = representations.count > 0 ?
            representations[0] : nil;
        if (first != nil)
            logicalSize = first.size;
    }
    if (representations.count == 0)
        representations = image_representations_from_data(data, &logicalSize);
    if (representations.count == 0)
        return nil;
    _reps = (id<NSImageRepProvider>)(representations.count == 1 ?
        representations[0] : representations);
    _size = logicalSize;
    return self;
}

- (instancetype)initWithPasteboard:(NSPasteboard *)pasteboard
{
    if (pasteboard == nil)
        return nil;
    static NSString * const imageTypes[] = {
        @"public.tiff", @"NSTIFFPboardType", @"public.png",
        @"public.jpeg", @"public.gif"
    };
    for (NSUInteger index = 0;
         index < sizeof(imageTypes) / sizeof(imageTypes[0]); index++) {
        NSData *data = [pasteboard dataForType:imageTypes[index]];
        NSImage *image = data == nil ? nil : [self initWithData:data];
        if (image != nil)
            return image;
    }
    return nil;
}

- (instancetype)initWithContentsOfURL:(NSURL *)url
{
    if (url == nil || !url.isFileURL)
        return nil;
    self = [super init];
    if (self == nil)
        return nil;
    NSSize logicalSize = NSZeroSize;
    NSArray *representations = image_representations_from_url(url, &logicalSize);
    PearsCGImageRepresentation *firstRepresentation =
        representations.count > 0 ? representations[0] : nil;
    if (firstRepresentation == nil || firstRepresentation->image == NULL)
        return nil;
    // Keep a single rep in the historical fast path. Multi-resolution sets
    // stay out of line in the existing provider slot, so NSImage's ABI is fixed.
    _reps = (id<NSImageRepProvider>)(representations.count == 1 ?
        representations[0] : representations);
    _size = logicalSize;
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
    _reps = (id<NSImageRepProvider>)[[NSCGImageRep alloc] initWithCGImage:image];
    if (_reps == nil)
        return nil;
    _size = size;
    _flags.sizeWasExplicitlySet = 1;
    return self;
}

- (NSString *)name { return _name; }

- (BOOL)setName:(NSString *)name
{
    if (_name != name && ![_name isEqualToString:name])
        image_invalidate_named_cache_entries(self);
    _name = [name copy];
    return YES;
}

- (NSSize)size
{
    // Tahoe derives a missing size from the representation provider. Keep this
    // lazy so callers that assign a size later are not overridden by metadata.
    if (!_flags.sizeWasExplicitlySet &&
        (_size.width <= 0.0 || _size.height <= 0.0)) {
        NSSize derived = [(id)_reps isKindOfClass:[NSImageRep class]] ?
            [(NSImageRep *)_reps size] : image_default_size_from_provider((id)_reps);
        _size = isfinite(derived.width) && isfinite(derived.height) &&
                derived.width > 0.0 && derived.height > 0.0 ?
            derived : NSZeroSize;
    }
    return _size;
}

- (void)setSize:(NSSize)size
{
    if (!isfinite(size.width) || !isfinite(size.height))
        return;
    if (size.width <= 0.0 || size.height <= 0.0) {
        _size = NSZeroSize;
        _flags.sizeWasExplicitlySet = 0;
        _flags.dirtied = 1;
        return;
    }
    _size = size;
    _flags.sizeWasExplicitlySet = 1;
    _flags.dirtied = 1;
}

- (NSColor *)backgroundColor { return _backgroundColor; }

- (void)setBackgroundColor:(NSColor *)color
{
    _backgroundColor = [color copy];
    _flags.dirtied = 1;
}

- (NSColor *)tintColor { return _tintColor; }

- (void)setTintColor:(NSColor *)color
{
    _tintColor = [color copy];
    _flags.dirtied = 1;
}

- (NSString *)accessibilityDescription
{
    return _accessibilityDescriptionBacking;
}

- (void)setAccessibilityDescription:(NSString *)description
{
    _accessibilityDescriptionBacking = [description copy];
}

- (BOOL)isValid
{
    if (!isfinite(_size.width) || !isfinite(_size.height) ||
        _size.width < 0.0 || _size.height < 0.0)
        return NO;
    id provider = (id)_reps;
    if (provider == nil)
        return YES;
    if ([provider isKindOfClass:[NSArray class]]) {
        for (id representation in (NSArray *)provider)
            if (([representation isKindOfClass:
                 [PearsCGImageRepresentation class]] &&
                 ((PearsCGImageRepresentation *)representation)->image != NULL) ||
                ([representation isKindOfClass:[NSImageRep class]] &&
                 (((NSImageRep *)representation).pixelsWide > 0 ||
                  ((NSImageRep *)representation).size.width > 0.0)) ||
                [representation isKindOfClass:
                    [PearsImageRepresentationModel class]])
                return YES;
        return NO;
    }
    return ([provider isKindOfClass:[NSImageRep class]] &&
            (((NSImageRep *)provider).pixelsWide > 0 ||
             ((NSImageRep *)provider).size.width > 0.0)) ||
        ([provider isKindOfClass:[PearsCGImageRepresentation class]] &&
            ((PearsCGImageRepresentation *)provider)->image != NULL) ||
        [provider isKindOfClass:[PearsImageRepresentationModel class]];
}

- (NSArray *)representations
{
    id provider = (id)_reps;
    if (provider == nil)
        return @[];
    if ([provider isKindOfClass:[NSArray class]])
        return [provider copy];
    return @[ provider ];
}

- (void)addRepresentation:(id)representation
{
    if (representation == nil)
        return;

    NSMutableArray *updated = [[NSMutableArray alloc] init];
    for (id existing in self.representations)
        [updated addObject:existing];
    [updated addObject:representation];
    _reps = (id<NSImageRepProvider>)[updated copy];
    _flags.dirtied = 1;
    if (!_flags.sizeWasExplicitlySet)
        _size = NSZeroSize;
    (void)self.size;
}

- (void)removeRepresentation:(id)representation
{
    if (representation == nil)
        return;

    NSMutableArray *updated = [[NSMutableArray alloc] init];
    BOOL removed = NO;
    for (id existing in self.representations) {
        if (!removed && existing == representation) {
            removed = YES;
            continue;
        }
        [updated addObject:existing];
    }
    if (!removed)
        return;
    if (updated.count == 0)
        _reps = nil;
    else if (updated.count == 1)
        _reps = (id<NSImageRepProvider>)updated[0];
    else
        _reps = (id<NSImageRepProvider>)[updated copy];
    _flags.dirtied = 1;
    if (!_flags.sizeWasExplicitlySet)
        _size = NSZeroSize;
    (void)self.size;
}

- (void)lockFocus
{
    @synchronized (self) {
        if (objc_getAssociatedObject(self, &PearsImageFocusStateKey) != nil)
            return;
        NSSize size = self.size;
        if (!isfinite(size.width) || !isfinite(size.height) ||
            size.width <= 0.0 || size.height <= 0.0 ||
            size.width > (double)PearsImageMaximumDimension ||
            size.height > (double)PearsImageMaximumDimension)
            return;
        double scale = 1.0;
        size_t width = (size_t)ceil(size.width * scale);
        size_t height = (size_t)ceil(size.height * scale);
        if (width == 0 || height == 0 || width > PearsImageMaximumDimension ||
            height > PearsImageMaximumDimension ||
            width > PearsImageMaximumPixels / height)
            return;
        CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
        if (colorSpace == NULL)
            return;
        CGContextRef bitmap = CGBitmapContextCreate(NULL, width, height, 8,
            width * 4, colorSpace,
            kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
        CGColorSpaceRelease(colorSpace);
        if (bitmap == NULL)
            return;
        PearsImageFocusState *state = [[PearsImageFocusState alloc] init];
        state.bitmapContext = bitmap;
        state.priorContext = [NSGraphicsContext currentContext];
        NSGraphicsContext *focusContext =
            [NSGraphicsContext graphicsContextWithCGContext:bitmap flipped:YES];
        if (focusContext == nil)
            return;
        objc_setAssociatedObject(self, &PearsImageFocusStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [NSGraphicsContext setCurrentContext:focusContext];
    }
}

- (void)unlockFocus
{
    @synchronized (self) {
        PearsImageFocusState *state =
            objc_getAssociatedObject(self, &PearsImageFocusStateKey);
        if (state == nil)
            return;
        [NSGraphicsContext setCurrentContext:state.priorContext];
        CGImageRef raster = CGBitmapContextCreateImage(state.bitmapContext);
        if (raster != NULL) {
            PearsCGImageRepresentation *representation =
                [[PearsCGImageRepresentation alloc] initWithCGImage:raster];
            CGImageRelease(raster);
            if (representation != nil) {
                representation->resolutionScale = 1.0;
                [self addRepresentation:representation];
                _size = NSMakeSize((double)representation->pixelWidth,
                                   (double)representation->pixelHeight);
                _flags.sizeWasExplicitlySet = 1;
            }
        }
        _flags.dirtied = 1;
        objc_setAssociatedObject(self, &PearsImageFocusStateKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)lockFocusFlipped:(BOOL)flipped
{
    _flags.flipped = flipped ? 1U : 0U;
    [self lockFocus];
}

- (void)lockFocusOnRepresentation:(id)representation
{
    if (representation != nil && [self.representations containsObject:representation])
        [self lockFocus];
}

- (void)lockFocusWithRect:(NSRect)rect context:(NSGraphicsContext *)context
                    hints:(NSDictionary *)hints flipped:(BOOL)flipped
{
    (void)rect;
    (void)hints;
    if (context != nil)
        [NSGraphicsContext setCurrentContext:context];
    [self lockFocusFlipped:flipped];
}

- (void)recache
{
    _flags.dirtied = 1;
    image_invalidate_named_cache_entries(self);
}

- (NSImageSymbolConfiguration *)symbolConfiguration
{
    return (NSImageSymbolConfiguration *)_configuration;
}

- (NSImageSymbolConfiguration *)_symbolConfiguration
{
    return self.symbolConfiguration;
}

- (NSString *)_symbolName
{
    return [self _isSymbolImage] ? _name : nil;
}

- (BOOL)_isSymbolImage
{
    return [objc_getAssociatedObject(self, &PearsImageSymbolMarkerKey) boolValue];
}

- (id)_symbolFont { return nil; }
- (long long)_symbolScale { return self.symbolConfiguration.scale; }
- (NSString *)_symbolDescription { return _accessibilityDescriptionBacking; }
- (NSColor *)templateTintColor { return _tintColor; }
- (void)setTemplateTintColor:(NSColor *)color { [self setTintColor:color]; }

- (instancetype)imageWithSymbolConfiguration:(NSImageSymbolConfiguration *)configuration
{
    if (configuration == nil)
        return self;
    NSImage *derived = [[[self class] alloc] initWithSize:self.size];
    if (derived == nil)
        return nil;
    derived->_reps = _reps;
    derived->_configuration = [configuration copy];
    objc_setAssociatedObject(derived, &PearsImageSymbolMarkerKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id configuredColors = configuration.colors;
    id configuredTint = [configuredColors isKindOfClass:[NSArray class]] &&
        [(NSArray *)configuredColors count] > 0 ?
        [(NSArray *)configuredColors objectAtIndex:0] : nil;
    if ([configuredTint isKindOfClass:[NSColor class]])
        derived.tintColor = configuredTint;
    derived->_name = [_name copy];
    derived->_accessibilityDescriptionBacking =
        [_accessibilityDescriptionBacking copy];
    derived->_flags.isTemplate = _flags.isTemplate;
    derived->_flags.sizeWasExplicitlySet = _flags.sizeWasExplicitlySet;
    double configuredSize = configuration.pointSize;
    if (isfinite(configuredSize) && configuredSize > 0.0)
        derived.size = NSMakeSize(configuredSize, configuredSize);
    return derived;
}

- (id)bestRepresentationForRect:(NSRect)rect
                        context:(NSGraphicsContext *)context
                          hints:(NSDictionary *)hints
{
    if (!isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0)
        return nil;

    id provider = (id)_reps;
    if (provider == nil)
        return nil;
    if (![provider isKindOfClass:[NSArray class]]) {
        if ([provider isKindOfClass:[PearsCGImageRepresentation class]])
            return ((PearsCGImageRepresentation *)provider)->image != NULL ?
                provider : nil;
        return provider;
    }

    // Providers may lazily expose catalog-backed representations. Prefer the
    // provider's image-aware method when present, as Tahoe does.
    SEL allForImage = NSSelectorFromString(@"allRepresentationsForImage:");
    if ([provider respondsToSelector:allForImage]) {
        id resolved = ((id (*)(id, SEL, id))objc_msgSend)(provider, allForImage,
                                                          self);
        if ([resolved isKindOfClass:[NSArray class]] && [resolved count] > 0)
            provider = resolved;
    }

    CGContextRef graphicsContext = context != nil ? context.CGContext : NULL;
    NSSize hintedSize = image_representation_size_hint(hints);
    NSRect selectionRect = rect;
    if (hintedSize.width > 0.0 && hintedSize.height > 0.0)
        selectionRect.size = hintedSize;
    PearsCGImageRepresentation *selected = nil;
    id colorSpaceHint = [hints objectForKey:@"NSImageHintColorSpace"];
    if (colorSpaceHint != nil) {
        NSMutableArray *matchingRepresentations = [[NSMutableArray alloc] init];
        for (id candidate in (NSArray *)provider) {
            if ([candidate isKindOfClass:
                    [PearsCGImageRepresentation class]] &&
                image_representation_matches_color_space(candidate,
                                                          colorSpaceHint))
                [matchingRepresentations addObject:candidate];
        }
        if (matchingRepresentations.count > 0)
            selected = image_representation_for_draw(
                matchingRepresentations, graphicsContext, selectionRect,
                NSZeroRect, self.size);
    }
    if (selected == nil)
        selected = image_representation_for_draw(provider, graphicsContext,
            selectionRect, NSZeroRect, self.size);
    if (selected != nil)
        return selected;

    return image_select_opaque_representation((NSArray *)provider,
        selectionRect, self.size, hintedSize);
}

- (unsigned long long)cacheMode
{
    return _flags.cacheMode;
}

- (void)setCacheMode:(unsigned long long)mode
{
    // NSImageCacheMode is a two-bit ABI field: default, always, never.
    if (mode > 2)
        return;
    _flags.cacheMode = (unsigned int)mode;
}

- (BOOL)isTemplate
{
    return _flags.isTemplate != 0;
}

- (void)setTemplate:(BOOL)isTemplate
{
    _flags.isTemplate = isTemplate ? 1U : 0U;
    _flags.dirtied = 1;
}

- (BOOL)matchesOnMultipleResolution
{
    return _flags.multipleResolutionMatching != 0;
}

- (void)setMatchesOnMultipleResolution:(signed char)matches
{
    _flags.multipleResolutionMatching = matches != 0;
}

- (BOOL)usesEPSOnResolutionMismatch
{
    return _flags.useEPSOnResolutionMismatch != 0;
}

- (void)setUsesEPSOnResolutionMismatch:(signed char)usesEPS
{
    _flags.useEPSOnResolutionMismatch = usesEPS != 0;
}

- (long long)resizingMode
{
    return _resizingMode;
}

- (void)setResizingMode:(long long)resizingMode
{
    _resizingMode = resizingMode;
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
    id publicRepresentation = nil;
    id storedRepresentations = (id)_reps;
    if ([storedRepresentations isKindOfClass:[NSImageRep class]]) {
        publicRepresentation = storedRepresentations;
    } else if ([storedRepresentations isKindOfClass:[NSArray class]]) {
        for (id candidate in (NSArray *)storedRepresentations) {
            if ([candidate isKindOfClass:[NSImageRep class]]) {
                publicRepresentation = candidate;
                break;
            }
        }
    }
    if (publicRepresentation != nil) {
        CGContextSaveGState(context);
        CGContextSetAlpha(context, alpha);
        BOOL drawn = [(NSImageRep *)publicRepresentation
            drawInRect:rect fromRect:fromRect operation:operation
            fraction:alpha respectFlipped:NO hints:nil];
        CGContextRestoreGState(context);
        if (drawn)
            return;
    }
    CGContextSaveGState(context);
    CGContextSetAlpha(context, alpha);
    CGContextSetBlendMode(context, blendMode);
    if (_backgroundColor != nil) {
        [_backgroundColor setFill];
        NSRectFillUsingOperation(rect, operation);
    }

    PearsCGImageRepresentation *representation = image_representation_for_draw(
        _reps, context, rect, fromRect, _size);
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
                // Template images use the active tint as a source-in mask.
                // This keeps alpha edges and the caller's compositing mode.
                if (_flags.isTemplate && _tintColor != nil) {
                    CGContextSaveGState(context);
                    CGContextClipToMask(context,
                        CGRectMake(croppedDestination.origin.x,
                                   croppedDestination.origin.y,
                                   croppedDestination.size.width,
                                   croppedDestination.size.height), crop);
                    CGContextSetBlendMode(context, kCGBlendModeNormal);
                    [_tintColor setFill];
                    CGContextFillRect(context,
                        CGRectMake(croppedDestination.origin.x,
                                   croppedDestination.origin.y,
                                   croppedDestination.size.width,
                                   croppedDestination.size.height));
                    CGContextRestoreGState(context);
                    CGImageRelease(crop);
                    CGContextRestoreGState(context);
                    return;
                }
                CGContextDrawImage(context,
                    CGRectMake(croppedDestination.origin.x,
                               croppedDestination.origin.y,
                               croppedDestination.size.width,
                               croppedDestination.size.height), crop);
                CGImageRelease(crop);
            }
        }
    } else {
        id opaque = nil;
        id reps = (id)_reps;
        if ([reps isKindOfClass:[NSArray class]])
            opaque = image_select_opaque_representation((NSArray *)reps,
                                                        rect, _size, NSZeroSize);
        else if (reps != nil &&
                 ![reps isKindOfClass:[PearsCGImageRepresentation class]])
            opaque = reps;
        SEL drawSelector = NSSelectorFromString(
            @"drawInRect:fromRect:operation:fraction:");
        if ([opaque respondsToSelector:drawSelector])
            ((void (*)(id, SEL, NSRect, NSRect, NSCompositingOperation,
                       double))objc_msgSend)(opaque, drawSelector, rect,
                fromRect, operation, alpha);
        else if ([opaque isKindOfClass:[PearsImageRepresentationModel class]])
            [(PearsImageRepresentationModel *)opaque drawInRect:rect
                fromRect:fromRect operation:operation fraction:alpha];
        else if ([opaque respondsToSelector:@selector(drawInRect:)])
            ((BOOL (*)(id, SEL, NSRect))objc_msgSend)(opaque,
                @selector(drawInRect:), rect);
        else if (_backgroundColor == nil) {
            CGContextRestoreGState(context);
            return;
        }
    }
    CGContextRestoreGState(context);
}

@end
