// SPDX-License-Identifier: MIT
#import <AppKit/NSImageRep.h>
#import <AppKit/NSBitmapGraphicsContext.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSURL.h>
#import <CoreGraphics/CGImageSource.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGDataProvider.h>
#import <CoreGraphics/CGPDFDocument.h>
#import <CoreGraphics/CGPDFPage.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>
#import <limits.h>
#import <stdio.h>
#import <string.h>

static BOOL NSRepDimensionsValid(NSInteger width, NSInteger height)
{
    return width > 0 && height > 0 && width <= 16384 && height <= 16384 &&
           (NSUInteger)width <= (64U * 1024U * 1024U) / (NSUInteger)height;
}

static char NSRepPDFDocumentKey;
static char NSRepPDFPageKey;
static char NSRepPDFRasterKey;
static char NSBitmapCGImageCacheKey;
static char NSCachedImageBackingKey;
static CGPDFDocumentRef NSRepPDFDocument(NSPDFImageRep *rep)
{
    NSValue *value = objc_getAssociatedObject(rep, &NSRepPDFDocumentKey);
    return value == nil ? NULL : [value pointerValue];
}

@implementation NSImageRep
+ (BOOL)supportsSecureCoding { return YES; }
+ (BOOL)canInitWithData:(NSData *)data
{
    if ([NSPDFImageRep canInitWithData:data])
        return YES;
    if (data.length < 4)
        return NO;
    CGImageSourceRef source = CGImageSourceCreateWithData(
        (__bridge CFDataRef)data, NULL);
    if (source == NULL)
        return NO;
    __strong id sourceOwner = (__bridge_transfer id)source;
    BOOL valid = CGImageSourceGetCount((__bridge CGImageSourceRef)sourceOwner) > 0;
    return valid;
}
+ (Class)imageRepClassForData:(NSData *)data
{
    if ([NSPDFImageRep canInitWithData:data])
        return [NSPDFImageRep class];
    if ([NSBitmapImageRep canInitWithData:data])
        return [NSBitmapImageRep class];
    return Nil;
}
+ (instancetype)imageRepWithData:(NSData *)data
{
    Class cls = [self imageRepClassForData:data];
    return cls == Nil ? nil : [[cls alloc] initWithData:data];
}
+ (NSArray *)imageRepsWithData:(NSData *)data
{
    if (![self canInitWithData:data])
        return @[];
    if ([NSPDFImageRep canInitWithData:data]) {
        id rep = [NSPDFImageRep imageRepWithData:data];
        return rep == nil ? @[] : @[rep];
    }
    return [NSBitmapImageRep imageRepsWithData:data];
}
+ (NSArray *)imageRepsWithContentsOfFile:(NSString *)path
{
    return path.length == 0 ? @[] :
        [self imageRepsWithContentsOfURL:[NSURL fileURLWithPath:path]];
}
+ (NSArray *)imageRepsWithContentsOfURL:(NSURL *)url
{
    if (url == nil || !url.isFileURL)
        return @[];
    NSData *data = [NSData dataWithContentsOfURL:url];
    return [self imageRepsWithData:data];
}
+ (NSArray *)imageTypes { return @[@"public.png", @"public.jpeg", @"public.gif",
                                  @"public.tiff", @"com.adobe.pdf"]; }
+ (NSArray *)imageFileTypes { return @[@"png", @"jpg", @"jpeg", @"gif",
                                      @"tif", @"tiff", @"pdf"]; }
+ (NSArray *)imagePasteboardTypes { return @[@"public.png", @"public.jpeg",
                                             @"public.tiff", @"com.adobe.pdf"]; }
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _size = NSZeroSize;
        _pixelsWide = 0;
        _pixelsHigh = 0;
        _repFlags.bitsPerSample = 8;
        _bitmapCacheLock._os_unfair_lock_opaque = 0;
    }
    return self;
}
- (instancetype)initWithData:(NSData *)data
{
    (void)data;
    return [self init];
}
- (NSSize)size { return _size; }
- (void)setSize:(NSSize)size
{
    if (isfinite(size.width) && isfinite(size.height) &&
        size.width >= 0 && size.height >= 0)
        _size = size;
}
- (NSInteger)pixelsWide { return _pixelsWide; }
- (void)setPixelsWide:(NSInteger)value
{
    if (value >= 0 && value <= INT_MAX) _pixelsWide = (int)value;
}
- (NSInteger)pixelsHigh { return _pixelsHigh; }
- (void)setPixelsHigh:(NSInteger)value
{
    if (value >= 0 && value <= INT_MAX) _pixelsHigh = (int)value;
}
- (NSInteger)bitsPerSample { return _repFlags.bitsPerSample; }
- (void)setBitsPerSample:(NSInteger)value
{
    if (value > 0 && value <= 255) _repFlags.bitsPerSample = (unsigned int)value;
}
- (NSString *)colorSpaceName { return _colorSpaceName; }
- (void)setColorSpaceName:(NSString *)name { _colorSpaceName = [name copy]; }
- (BOOL)hasAlpha { return _repFlags.hasAlpha != 0; }
- (void)setAlpha:(BOOL)value { _repFlags.hasAlpha = value ? 1U : 0U; }
- (BOOL)isOpaque { return _repFlags.isOpaque != 0; }
- (void)setOpaque:(BOOL)value { _repFlags.isOpaque = value ? 1U : 0U; }
- (BOOL)draw { return NO; }
- (BOOL)drawAtPoint:(NSPoint)point
{
    NSSize size = self.size;
    return [self drawInRect:NSMakeRect(point.x, point.y, size.width, size.height)];
}
- (BOOL)drawInRect:(NSRect)rect
{
    return [self drawInRect:rect fromRect:NSZeroRect operation:2 fraction:1.0
             respectFlipped:NO hints:nil];
}
- (BOOL)drawInRect:(NSRect)rect fromRect:(NSRect)source
         operation:(NSUInteger)operation fraction:(CGFloat)fraction
    respectFlipped:(BOOL)respectFlipped hints:(NSDictionary *)hints
{
    (void)operation; (void)respectFlipped; (void)hints;
    if (!isfinite(fraction) || fraction <= 0 || rect.size.width <= 0 ||
        rect.size.height <= 0) return NO;
    CGImageRef image = [self CGImageForProposedRect:NULL
        context:[NSGraphicsContext currentContext] hints:hints];
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (image == NULL || context == NULL) return NO;
    CGRect destination = CGRectMake(rect.origin.x, rect.origin.y,
                                    rect.size.width, rect.size.height);
    CGContextSaveGState(context);
    CGContextSetAlpha(context, fraction > 1 ? 1 : fraction);
    if (source.size.width > 0 && source.size.height > 0) {
        NSSize size = self.size;
        if (size.width > 0 && size.height > 0) {
            CGRect cropRect = CGRectMake(source.origin.x * CGImageGetWidth(image) /
                size.width, source.origin.y * CGImageGetHeight(image) / size.height,
                source.size.width * CGImageGetWidth(image) / size.width,
                source.size.height * CGImageGetHeight(image) / size.height);
            CGImageRef crop = CGImageCreateWithImageInRect(image, cropRect);
            if (crop != NULL) {
                CGContextDrawImage(context, destination, crop);
                CGImageRelease(crop);
            }
        }
    } else {
        CGContextDrawImage(context, destination, image);
    }
    CGContextRestoreGState(context);
    return YES;
}
- (CGImageRef)CGImageForProposedRect:(NSRect *)rect
                             context:(NSGraphicsContext *)context
                               hints:(NSDictionary *)hints
{
    (void)rect; (void)context; (void)hints;
    return NULL;
}
- (id)copyWithZone:(NSZone *)zone
{
    NSImageRep *copy = [[[self class] allocWithZone:zone] init];
    copy.size = self.size;
    copy.pixelsWide = self.pixelsWide;
    copy.pixelsHigh = self.pixelsHigh;
    copy.bitsPerSample = self.bitsPerSample;
    copy.colorSpaceName = self.colorSpaceName;
    copy.alpha = self.hasAlpha;
    copy.opaque = self.isOpaque;
    return copy;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    SEL doubleKey = NSSelectorFromString(@"encodeDouble:forKey:");
    SEL integerKey = NSSelectorFromString(@"encodeInteger:forKey:");
    SEL objectKey = NSSelectorFromString(@"encodeObject:forKey:");
    SEL boolKey = NSSelectorFromString(@"encodeBool:forKey:");
    if ([coder respondsToSelector:doubleKey]) {
        ((void (*)(id, SEL, double, id))objc_msgSend)(coder, doubleKey,
            _size.width, @"NSWidth");
        ((void (*)(id, SEL, double, id))objc_msgSend)(coder, doubleKey,
            _size.height, @"NSHeight");
    }
    if ([coder respondsToSelector:integerKey])
        ((void (*)(id, SEL, NSInteger, id))objc_msgSend)(coder, integerKey,
            self.bitsPerSample, @"NSBitsPerSample");
    if ([coder respondsToSelector:objectKey])
        ((void (*)(id, SEL, id, id))objc_msgSend)(coder, objectKey,
            _colorSpaceName, @"NSColorSpaceName");
    if ([coder respondsToSelector:boolKey])
        ((void (*)(id, SEL, BOOL, id))objc_msgSend)(coder, boolKey,
            self.hasAlpha, @"NSHasAlpha");
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self != nil) {
        SEL doubleKey = NSSelectorFromString(@"decodeDoubleForKey:");
        SEL integerKey = NSSelectorFromString(@"decodeIntegerForKey:");
        SEL objectKey = NSSelectorFromString(@"decodeObjectForKey:");
        SEL boolKey = NSSelectorFromString(@"decodeBoolForKey:");
        if ([coder respondsToSelector:doubleKey]) {
            double width = ((double (*)(id, SEL, id))objc_msgSend)(
                coder, doubleKey, @"NSWidth");
            double height = ((double (*)(id, SEL, id))objc_msgSend)(
                coder, doubleKey, @"NSHeight");
            _size = NSMakeSize(width, height);
        }
        if ([coder respondsToSelector:integerKey]) {
            self.bitsPerSample = ((NSInteger (*)(id, SEL, id))objc_msgSend)(
                coder, integerKey, @"NSBitsPerSample");
            self.pixelsWide = ((NSInteger (*)(id, SEL, id))objc_msgSend)(
                coder, integerKey, @"NSPixelsWide");
            self.pixelsHigh = ((NSInteger (*)(id, SEL, id))objc_msgSend)(
                coder, integerKey, @"NSPixelsHigh");
        }
        if ([coder respondsToSelector:objectKey])
            self.colorSpaceName = ((id (*)(id, SEL, id))objc_msgSend)(
                coder, objectKey, @"NSColorSpaceName");
        if ([coder respondsToSelector:boolKey])
            self.alpha = ((BOOL (*)(id, SEL, id))objc_msgSend)(
                coder, boolKey, @"NSHasAlpha");
    }
    return self;
}
@end

@implementation NSBitmapImageRep
+ (instancetype)imageRepWithData:(NSData *)data
{
    return [[self alloc] initWithData:data];
}
+ (NSArray *)imageRepsWithData:(NSData *)data
{
    if (data == nil) return @[];
    CGImageSourceRef source = CGImageSourceCreateWithData(
        (__bridge CFDataRef)data, NULL);
    if (source == NULL) return @[];
    __strong id sourceOwner = (__bridge_transfer id)source;
    source = (__bridge CGImageSourceRef)sourceOwner;
    NSMutableArray *result = [[NSMutableArray alloc] init];
    size_t count = CGImageSourceGetCount(source);
    for (size_t i = 0; i < count; i++) {
        CGImageRef image = CGImageSourceCreateImageAtIndex(source, i, NULL);
        if (image != NULL) {
            NSBitmapImageRep *rep = [[self alloc] initWithCGImage:image];
            if (rep != nil) [result addObject:rep];
            CGImageRelease(image);
        }
    }
    return [result copy];
}
- (instancetype)initWithData:(NSData *)data
{
    NSArray *reps = [[self class] imageRepsWithData:data];
    if (reps.count == 0) return nil;
    return [reps objectAtIndex:0];
}
- (instancetype)initWithBitmapDataPlanes:(unsigned char **)planes
                              pixelsWide:(NSInteger)wide pixelsHigh:(NSInteger)high
                            bitsPerSample:(NSInteger)sample samplesPerPixel:(NSInteger)samples
                                hasAlpha:(BOOL)alpha isPlanar:(BOOL)planar
                         colorSpaceName:(NSString *)name bytesPerRow:(NSInteger)row
                            bitsPerPixel:(NSInteger)pixel
{
    return [self initWithBitmapDataPlanes:planes pixelsWide:wide pixelsHigh:high
        bitsPerSample:sample samplesPerPixel:samples hasAlpha:alpha isPlanar:planar
        colorSpaceName:name bitmapFormat:0 bytesPerRow:row bitsPerPixel:pixel];
}
- (instancetype)initWithBitmapDataPlanes:(unsigned char **)planes
                              pixelsWide:(NSInteger)wide pixelsHigh:(NSInteger)high
                            bitsPerSample:(NSInteger)sample samplesPerPixel:(NSInteger)samples
                                hasAlpha:(BOOL)alpha isPlanar:(BOOL)planar
                         colorSpaceName:(NSString *)name bitmapFormat:(NSUInteger)format
                            bytesPerRow:(NSInteger)row bitsPerPixel:(NSInteger)pixel
{
    if (!NSRepDimensionsValid(wide, high) || sample < 1 || sample > 16 ||
        samples < 1 || samples > 5 || row < 0 || pixel < 1 || pixel > 64)
        return nil;
    NSUInteger bitsPerRow = planar ? (NSUInteger)wide * (NSUInteger)sample :
        (NSUInteger)wide * (NSUInteger)pixel;
    NSUInteger minimum = (bitsPerRow + 7U) / 8U;
    if ((NSUInteger)row < minimum || (NSUInteger)row > 128U * 1024U * 1024U ||
        (NSUInteger)row > NSUIntegerMax / (NSUInteger)high) return nil;
    self = [super init];
    if (self == nil) return nil;
    NSUInteger planeCount = planar ? (NSUInteger)samples : 1U;
    NSMutableArray *planeData = [[NSMutableArray alloc] initWithCapacity:planeCount];
    for (NSUInteger index = 0; index < planeCount; index++) {
        NSMutableData *buffer = [[NSMutableData alloc] initWithLength:
            (NSUInteger)row * (NSUInteger)high];
        if (buffer == nil) return nil;
        if (planes != NULL && planes[index] != NULL)
            memcpy(buffer.mutableBytes, planes[index], buffer.length);
        [planeData addObject:buffer];
    }
    if (planar) {
        _backing = [planeData copy];
        _moreRepFlags.isPlanar = 1;
        _moreRepFlags.explicitPlanes = 1;
        _mutableDataBacking = [planeData objectAtIndex:0];
    } else {
        _mutableDataBacking = [planeData objectAtIndex:0];
    }
    _bytesPerRow = (unsigned int)row;
    _moreRepFlags.bitsPerPixel = (unsigned int)(planar ?
        (NSUInteger)sample * (NSUInteger)samples : (NSUInteger)pixel);
    _moreRepFlags.bitmapFormat = (unsigned int)(format & 7U);
    _moreRepFlags.dataLoaded = 1;
    self.pixelsWide = wide; self.pixelsHigh = high;
    self.bitsPerSample = sample; self.alpha = alpha;
    self.colorSpaceName = name;
    self.size = NSMakeSize(wide, high);
    return self;
}
- (instancetype)initWithCGImage:(CGImageRef)image
{
    if (image == NULL) return nil;
    size_t width = CGImageGetWidth(image), height = CGImageGetHeight(image);
    if (!NSRepDimensionsValid((NSInteger)width, (NSInteger)height))
        return nil;
    size_t row = width * 4U;
    if (row > NSUIntegerMax / height) return nil;
    self = [super init];
    if (self == nil) return nil;
    _mutableDataBacking = [[NSMutableData alloc] initWithLength:row * height];
    if (_mutableDataBacking == nil) return nil;
    CGColorSpaceRef color = CGColorSpaceCreateDeviceRGB();
    CGContextRef ctx = color == NULL ? NULL : CGBitmapContextCreate(
        _mutableDataBacking.mutableBytes, width, height, 8, row, color,
        kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    if (color != NULL) CGColorSpaceRelease(color);
    if (ctx == NULL) return nil;
    CGContextDrawImage(ctx, CGRectMake(0, 0, width, height), image);
    CGContextRelease(ctx);
    _bytesPerRow = (unsigned int)row;
    _moreRepFlags.bitsPerPixel = 32;
    _moreRepFlags.dataLoaded = 1;
    self.pixelsWide = (NSInteger)width; self.pixelsHigh = (NSInteger)height;
    self.bitsPerSample = 8; self.alpha = YES;
    self.colorSpaceName = @"NSCalibratedRGBColorSpace";
    self.size = NSMakeSize((double)width, (double)height);
    return self;
}
- (unsigned char *)bitmapData
{
    objc_setAssociatedObject(self, &NSBitmapCGImageCacheKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return _mutableDataBacking.mutableBytes;
}
- (BOOL)isPlanar { return _moreRepFlags.isPlanar != 0; }
- (NSInteger)samplesPerPixel
{
    if (_moreRepFlags.isPlanar)
        return _moreRepFlags.bitsPerPixel / (self.bitsPerSample > 0 ?
                                               self.bitsPerSample : 1);
    NSInteger sampleBits = self.bitsPerSample;
    return _moreRepFlags.bitsPerPixel / (sampleBits > 0 ? sampleBits : 1);
}
- (NSInteger)bitsPerPixel { return _moreRepFlags.bitsPerPixel; }
- (NSInteger)bytesPerRow { return _bytesPerRow; }
- (NSUInteger)bitmapFormat { return _moreRepFlags.bitmapFormat; }
- (CGImageRef)CGImage
{
    return [self CGImageForProposedRect:NULL context:nil hints:nil];
}
- (CGImageRef)CGImageForProposedRect:(NSRect *)rect context:(NSGraphicsContext *)context
                               hints:(NSDictionary *)hints
{
    (void)context; (void)hints;
    NSCGImageRep *cached = objc_getAssociatedObject(self,
                                                     &NSBitmapCGImageCacheKey);
    if (cached != nil) {
        if (rect != NULL)
            *rect = NSMakeRect(0, 0, self.size.width, self.size.height);
        return cached.CGImage;
    }
    if (_mutableDataBacking == nil || self.pixelsWide <= 0 ||
        self.pixelsHigh <= 0 || self.bitsPerSample != 8 ||
        self.samplesPerPixel != 4 || self.bitsPerPixel != 32 || self.isPlanar)
        return NULL;
    CGColorSpaceRef color = CGColorSpaceCreateDeviceRGB();
    if (color == NULL) return NULL;
    CGDataProviderRef provider = CGDataProviderCreateWithCFData(
        (__bridge CFDataRef)_mutableDataBacking);
    CGImageRef image = provider == NULL ? NULL : CGImageCreate(
        (size_t)self.pixelsWide, (size_t)self.pixelsHigh, 8, 32,
        _bytesPerRow, color, kCGImageAlphaPremultipliedLast |
        kCGBitmapByteOrder32Big, provider, NULL, false, kCGRenderingIntentDefault);
    if (provider != NULL) CGDataProviderRelease(provider);
    CGColorSpaceRelease(color);
    if (image == NULL) return NULL;
    NSCGImageRep *newRep = [[NSCGImageRep alloc] initWithCGImage:image];
    CGImageRelease(image);
    if (newRep == nil) return NULL;
    objc_setAssociatedObject(self, &NSBitmapCGImageCacheKey, newRep,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (rect != NULL) *rect = NSMakeRect(0, 0, self.size.width, self.size.height);
    return newRep.CGImage;
}
- (void)setProperty:(NSString *)property withValue:(id)value
{
    if (property == nil) return;
    if (_properties == nil) _properties = [[NSMutableDictionary alloc] init];
    if (value == nil) [_properties removeObjectForKey:property];
    else [_properties setObject:value forKey:property];
}
- (void)setProperty:(NSString *)property value:(id)value
{
    [self setProperty:property withValue:value];
}
- (id)valueForProperty:(NSString *)property { return [_properties objectForKey:property]; }
@end

@implementation NSCGImageRep
- (instancetype)initWithCGImage:(CGImageRef)image
{
    if (image == NULL || !NSRepDimensionsValid((NSInteger)CGImageGetWidth(image),
                                                (NSInteger)CGImageGetHeight(image)))
        return nil;
    self = [super init];
    if (self != nil) {
        _cgImage = CGImageRetain(image);
        self.pixelsWide = (NSInteger)CGImageGetWidth(image);
        self.pixelsHigh = (NSInteger)CGImageGetHeight(image);
        self.size = NSMakeSize((double)self.pixelsWide, (double)self.pixelsHigh);
        self.alpha = CGImageGetAlphaInfo(image) != kCGImageAlphaNone &&
                     CGImageGetAlphaInfo(image) != kCGImageAlphaNoneSkipFirst &&
                     CGImageGetAlphaInfo(image) != kCGImageAlphaNoneSkipLast;
    }
    return self;
}
- (void)dealloc { if (_cgImage != NULL) CGImageRelease(_cgImage); }
- (CGImageRef)CGImage { return _cgImage; }
- (CGImageRef)CGImageForProposedRect:(NSRect *)rect context:(NSGraphicsContext *)context
                               hints:(NSDictionary *)hints
{
    (void)context; (void)hints;
    if (rect != NULL) *rect = NSMakeRect(0, 0, self.size.width, self.size.height);
    return _cgImage;
}
@end

@implementation NSCachedImageRep
- (instancetype)initWithSize:(NSSize)size depth:(int)depth separate:(BOOL)separate
                       alpha:(BOOL)alpha
{
    (void)depth;
    (void)separate;
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width <= 0.0 || size.height <= 0.0 ||
        size.width > 16384.0 || size.height > 16384.0)
        return nil;
    NSInteger width = (NSInteger)ceil(size.width);
    NSInteger height = (NSInteger)ceil(size.height);
    if ((NSUInteger)width > (64U * 1024U * 1024U) / (NSUInteger)height)
        return nil;
    self = [super init];
    if (self != nil) {
        self.size = size;
        self.alpha = alpha;
        NSBitmapImageRep *backing = [[NSBitmapImageRep alloc]
            initWithBitmapDataPlanes:NULL pixelsWide:width pixelsHigh:height
            bitsPerSample:8 samplesPerPixel:4 hasAlpha:alpha isPlanar:NO
            colorSpaceName:@"NSCalibratedRGBColorSpace"
            bytesPerRow:width * 4 bitsPerPixel:32];
        if (backing == nil)
            return nil;
        objc_setAssociatedObject(self, &NSCachedImageBackingKey, backing,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (instancetype)initWithWindow:(id)window rect:(NSRect)rect
{
    self = [self initWithSize:rect.size depth:0 separate:NO alpha:YES];
    if (self != nil) { _window = window; _origin = rect.origin; }
    return self;
}
- (NSRect)rect { return NSMakeRect(_origin.x, _origin.y, self.size.width, self.size.height); }
- (id)window { return _window; }
- (NSInteger)pixelsWide { return (NSInteger)ceil(self.size.width); }
- (NSInteger)pixelsHigh { return (NSInteger)ceil(self.size.height); }
- (NSInteger)bitsPerSample { return 8; }
- (NSInteger)samplesPerPixel { return 4; }
- (NSString *)colorSpaceName { return @"NSCalibratedRGBColorSpace"; }
- (BOOL)draw
{
    NSBitmapImageRep *backing = objc_getAssociatedObject(
        self, &NSCachedImageBackingKey);
    return backing != nil && [backing drawInRect:self.rect];
}
- (BOOL)drawInRect:(NSRect)rect fromRect:(NSRect)source
         operation:(NSUInteger)operation fraction:(CGFloat)fraction
    respectFlipped:(BOOL)respectFlipped hints:(NSDictionary *)hints
{
    NSBitmapImageRep *backing = objc_getAssociatedObject(
        self, &NSCachedImageBackingKey);
    return backing != nil && [backing drawInRect:rect fromRect:source
        operation:operation fraction:fraction respectFlipped:respectFlipped
        hints:hints];
}
- (CGImageRef)CGImageForProposedRect:(NSRect *)rect
                             context:(NSGraphicsContext *)context
                               hints:(NSDictionary *)hints
{
    NSBitmapImageRep *backing = objc_getAssociatedObject(
        self, &NSCachedImageBackingKey);
    if (backing == nil)
        return NULL;
    if (rect != NULL)
        *rect = self.rect;
    return [backing CGImageForProposedRect:rect context:context hints:hints];
}
@end

@implementation NSCustomImageRep
@dynamic flipped;
- (instancetype)initWithDrawSelector:(SEL)selector delegate:(id)delegate
{
    self = [super init];
    if (self != nil) { _drawMethod = selector; _drawObject = delegate; }
    return self;
}
- (instancetype)initWithSize:(NSSize)size drawHandler:(void (^)(void))handler
{ return [self initWithSize:size flipped:NO drawingHandler:^(__unused NSRect rect) {
    if (handler != nil) handler();
}]; }
- (instancetype)initWithSize:(NSSize)size flipped:(BOOL)flipped
                drawHandler:(void (^)(void))handler
{ self = [self initWithSize:size drawHandler:handler]; self.flipped = flipped; return self; }
- (instancetype)initWithSize:(NSSize)size flipped:(BOOL)flipped
              drawingHandler:(void (^)(NSRect))handler
{
    self = [super init];
    if (self != nil) {
        self.size = size;
        objc_setAssociatedObject(self, @selector(draw), handler,
                                 OBJC_ASSOCIATION_COPY_NONATOMIC);
        self.flipped = flipped;
    }
    return self;
}
- (BOOL)draw
{
    id handler = objc_getAssociatedObject(self, @selector(draw));
    if (handler != nil) { ((void (^)(NSRect))handler)(NSMakeRect(0, 0,
        self.size.width, self.size.height)); return YES; }
    if (_drawObject != nil && _drawMethod != NULL &&
        [_drawObject respondsToSelector:_drawMethod]) {
        ((void (*)(id, SEL))objc_msgSend)(_drawObject, _drawMethod);
        return YES;
    }
    return NO;
}
- (SEL)drawSelector { return _drawMethod; }
- (id)delegate { return _drawObject; }
- (BOOL)isFlipped { return objc_getAssociatedObject(self, @selector(isFlipped)) != nil; }
- (void)setFlipped:(BOOL)value
{
    objc_setAssociatedObject(self, @selector(isFlipped), value ? @YES : nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (BOOL)drawInRect:(NSRect)rect fromRect:(NSRect)source
         operation:(NSUInteger)operation fraction:(CGFloat)fraction
    respectFlipped:(BOOL)respectFlipped hints:(NSDictionary *)hints
{
    (void)rect; (void)source; (void)operation; (void)fraction;
    (void)respectFlipped; (void)hints;
    return [self draw];
}
@end

@implementation NSPDFImageRep
+ (BOOL)canInitWithData:(NSData *)data
{
    if (data.length < 5) return NO;
    const unsigned char *bytes = data.bytes;
    return memcmp(bytes, "%PDF-", 5) == 0;
}
+ (instancetype)imageRepWithData:(NSData *)data { return [[self alloc] initWithData:data]; }
- (instancetype)initWithData:(NSData *)data
{
    if (![NSPDFImageRep canInitWithData:data]) return nil;
    self = [super init];
    if (self == nil) return nil;
    _pdfData = [data copy];
    CGDataProviderRef provider = CGDataProviderCreateWithCFData((__bridge CFDataRef)data);
    CGPDFDocumentRef document = provider == NULL ? NULL :
        CGPDFDocumentCreateWithProvider(provider);
    if (provider != NULL) CGDataProviderRelease(provider);
    if (document == NULL) return nil;
    objc_setAssociatedObject(self, &NSRepPDFDocumentKey,
        [NSValue valueWithPointer:document], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.currentPage = 0;
    return self;
}
- (void)dealloc
{
    CGPDFDocumentRef document = NSRepPDFDocument(self);
    if (document != NULL) CGPDFDocumentRelease(document);
}
- (NSInteger)pageCount
{
    CGPDFDocumentRef document = NSRepPDFDocument(self);
    return document == NULL ? 0 : (NSInteger)CGPDFDocumentGetNumberOfPages(document);
}
- (NSInteger)currentPage
{
    NSNumber *number = objc_getAssociatedObject(self, &NSRepPDFPageKey);
    return number == nil ? 0 : number.integerValue;
}
- (void)setCurrentPage:(NSInteger)page
{
    if (page < 0 || page >= self.pageCount) return;
    objc_setAssociatedObject(self, &NSRepPDFPageKey, @(page),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &NSRepPDFRasterKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    CGPDFPageRef pdfPage = CGPDFDocumentGetPage(NSRepPDFDocument(self),
                                                (size_t)page + 1);
    CGRect bounds = pdfPage == NULL ? CGRectZero : CGPDFPageGetBoxRect(pdfPage, kCGPDFCropBox);
    self.size = NSMakeSize(bounds.size.width, bounds.size.height);
}
- (NSData *)PDFRepresentation { return _pdfData; }
- (NSRect)bounds
{
    CGPDFDocumentRef document = NSRepPDFDocument(self);
    CGPDFPageRef page = document == NULL ? NULL :
        CGPDFDocumentGetPage(document, (size_t)self.currentPage + 1);
    CGRect bounds = page == NULL ? CGRectZero : CGPDFPageGetBoxRect(page, kCGPDFCropBox);
    return NSMakeRect(bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height);
}
- (BOOL)draw
{
    CGPDFDocumentRef document = NSRepPDFDocument(self);
    CGPDFPageRef page = document == NULL ? NULL :
        CGPDFDocumentGetPage(document, (size_t)self.currentPage + 1);
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (page == NULL || context == NULL) return NO;
    CGContextDrawPDFPage(context, page);
    return YES;
}
- (CGImageRef)CGImageForProposedRect:(NSRect *)rect
                             context:(NSGraphicsContext *)context
                               hints:(NSDictionary *)hints
{
    (void)context; (void)hints;
    NSCGImageRep *cached = objc_getAssociatedObject(self, &NSRepPDFRasterKey);
    if (cached != nil) {
        if (rect != NULL)
            *rect = NSMakeRect(0, 0, self.size.width, self.size.height);
        return cached.CGImage;
    }
    NSSize size = self.size;
    if (!NSRepDimensionsValid((NSInteger)ceil(size.width),
                              (NSInteger)ceil(size.height)))
        return NULL;
    size_t width = (size_t)ceil(size.width), height = (size_t)ceil(size.height);
    CGColorSpaceRef color = CGColorSpaceCreateDeviceRGB();
    if (color == NULL) return NULL;
    CGContextRef bitmap = CGBitmapContextCreate(NULL, width, height, 8,
        width * 4, color, kCGImageAlphaPremultipliedLast |
        kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(color);
    if (bitmap == NULL) return NULL;
    CGPDFDocumentRef document = NSRepPDFDocument(self);
    CGPDFPageRef page = document == NULL ? NULL :
        CGPDFDocumentGetPage(document, (size_t)self.currentPage + 1);
    if (page != NULL) {
        CGRect target = CGRectMake(0, 0, (CGFloat)width, (CGFloat)height);
        CGContextConcatCTM(bitmap, CGPDFPageGetDrawingTransform(
            page, kCGPDFCropBox, target, 0, true));
        CGContextDrawPDFPage(bitmap, page);
    }
    CGImageRef image = page == NULL ? NULL : CGBitmapContextCreateImage(bitmap);
    CGContextRelease(bitmap);
    if (image == NULL) return NULL;
    cached = [[NSCGImageRep alloc] initWithCGImage:image];
    CGImageRelease(image);
    if (cached == nil) return NULL;
    objc_setAssociatedObject(self, &NSRepPDFRasterKey, cached,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (rect != NULL) *rect = NSMakeRect(0, 0, size.width, size.height);
    return cached.CGImage;
}
@end

@implementation NSEPSImageRep
+ (BOOL)canInitWithData:(NSData *)data
{
    return data.length >= 4 && memcmp(data.bytes, "%!PS", 4) == 0;
}
+ (instancetype)imageRepWithData:(NSData *)data { return [[self alloc] initWithData:data]; }
- (instancetype)initWithData:(NSData *)data
{
    if (![NSEPSImageRep canInitWithData:data]) return nil;
    self = [super init];
    if (self == nil) return nil;
    _epsData = [data copy];
    // EPS is PostScript, not PDF. Keep the source intact and recognize the
    // standard DSC bounding-box comments without invoking a PostScript engine.
    const char *bytes = data.bytes;
    NSUInteger length = data.length < 1024U * 1024U ? data.length :
                                                        1024U * 1024U;
    const char *cursor = bytes;
    const char *end = bytes + length;
    while (cursor < end) {
        const char *lineEnd = memchr(cursor, '\n', (size_t)(end - cursor));
        if (lineEnd == NULL) lineEnd = end;
        double x0, y0, x1, y1;
        if ((size_t)(lineEnd - cursor) > 14 &&
            memcmp(cursor, "%%BoundingBox:", 14) == 0 &&
            (size_t)(lineEnd - cursor) - 14 < 128) {
            char line[128];
            size_t lineLength = (size_t)(lineEnd - cursor) - 14;
            memcpy(line, cursor + 14, lineLength);
            line[lineLength] = '\0';
            if (sscanf(line, "%lf %lf %lf %lf", &x0, &y0, &x1, &y1) == 4 &&
                isfinite(x0) && isfinite(y0) && isfinite(x1) && isfinite(y1) &&
                x1 > x0 && y1 > y0) {
                _bBoxOrigin = NSMakePoint(x0, y0);
                self.size = NSMakeSize(x1 - x0, y1 - y0);
                break;
            }
        }
        cursor = lineEnd == end ? end : lineEnd + 1;
    }
    // The EPS payload and DSC bounds are preserved, but drawing is intentionally
    // unavailable: no sandbox-safe PostScript interpreter is part of this build.
    return self;
}
- (NSRect)boundingBox
{
    NSSize size = self.size;
    return NSMakeRect(_bBoxOrigin.x, _bBoxOrigin.y, size.width, size.height);
}
- (NSData *)EPSRepresentation { return [_epsData copy]; }
@end

@implementation NSPICTImageRep
+ (BOOL)canInitWithData:(NSData *)data
{
    if (data.length < 522) return NO;
    const unsigned char *bytes = data.bytes;
    // A standard PICT file has a 512-byte file header followed by the
    // picture size and frame rectangle. Accept the common zero-filled
    // header only when its declared frame is non-empty.
    NSUInteger offset = 512;
    if (bytes[0] != 0 || bytes[1] != 0 || bytes[2] != 0 || bytes[3] != 0)
        return NO;
    const unsigned char *rect = bytes + offset + 2;
    NSInteger top = (NSInteger)((rect[0] << 8) | rect[1]);
    NSInteger left = (NSInteger)((rect[2] << 8) | rect[3]);
    NSInteger bottom = (NSInteger)((rect[4] << 8) | rect[5]);
    NSInteger right = (NSInteger)((rect[6] << 8) | rect[7]);
    return right > left && bottom > top;
}
+ (instancetype)imageRepWithData:(NSData *)data { return [[self alloc] initWithData:data]; }
- (instancetype)initWithData:(NSData *)data
{
    if (![NSPICTImageRep canInitWithData:data]) return nil;
    self = [super init];
    if (self == nil) return nil;
    _pictData = [data copy];
    NSUInteger offset = 512U;
    if (data.length >= offset + 10) {
        const unsigned char *bytes = data.bytes;
        const unsigned char *rect = bytes + offset + 2;
        NSInteger top = (NSInteger)((rect[0] << 8) | rect[1]);
        NSInteger left = (NSInteger)((rect[2] << 8) | rect[3]);
        NSInteger bottom = (NSInteger)((rect[4] << 8) | rect[5]);
        NSInteger right = (NSInteger)((rect[6] << 8) | rect[7]);
        if (right > left && bottom > top) {
            _pictOrigin = NSMakePoint(left, top);
            self.size = NSMakeSize(right - left, bottom - top);
        }
    }
    // The PICT payload and frame are preserved, but drawing is intentionally
    // unavailable until a compatible, bounded QuickDraw decoder is available.
    return self;
}
- (NSRect)boundingBox
{
    NSSize size = self.size;
    return NSMakeRect(_pictOrigin.x, _pictOrigin.y, size.width, size.height);
}
- (NSData *)PICTRepresentation { return [_pictData copy]; }
@end
