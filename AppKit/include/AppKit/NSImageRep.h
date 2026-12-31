// SPDX-License-Identifier: MIT
#pragma once

#import <CoreGraphics/CGImage.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSData.h>
#import <Foundation/NSGeometry.h>

@class NSArray, NSDictionary, NSMutableArray, NSMutableData, NSMutableDictionary;
@class NSCoder, NSGraphicsContext, NSURL, NSPasteboard;

@interface NSImageRep : NSObject <NSCopying, NSSecureCoding> {
@private
    NSString *_colorSpaceName;
    struct { unsigned int hasAlpha:1; unsigned int isOpaque:1;
        unsigned int x2:2; unsigned int loadState:2; unsigned int x4:2;
        unsigned int bitsPerSample:8; unsigned int internalLayoutDirection:2;
        unsigned int gsaved:14; } _repFlags;
    int _pixelsWide;
    NSSize _size;
    int _pixelsHigh;
    NSMutableArray *_bitmapCache;
    struct { unsigned int _os_unfair_lock_opaque; } _bitmapCacheLock;
}
+ (BOOL)canInitWithData:(NSData *)data;
+ (Class)imageRepClassForData:(NSData *)data;
+ (instancetype)imageRepWithData:(NSData *)data;
+ (NSArray *)imageRepsWithContentsOfFile:(NSString *)path;
+ (NSArray *)imageRepsWithContentsOfURL:(NSURL *)url;
+ (NSArray *)imageRepsWithData:(NSData *)data;
+ (NSArray *)imageTypes;
+ (NSArray *)imageFileTypes;
+ (NSArray *)imagePasteboardTypes;
- (instancetype)initWithData:(NSData *)data;
@property (nonatomic) NSSize size;
@property (nonatomic) NSInteger pixelsWide;
@property (nonatomic) NSInteger pixelsHigh;
@property (nonatomic) NSInteger bitsPerSample;
@property (nonatomic, copy) NSString *colorSpaceName;
@property (nonatomic, getter=hasAlpha) BOOL alpha;
@property (nonatomic, getter=isOpaque) BOOL opaque;
- (BOOL)draw;
- (BOOL)drawAtPoint:(NSPoint)point;
- (BOOL)drawInRect:(NSRect)rect;
- (BOOL)drawInRect:(NSRect)rect fromRect:(NSRect)source
         operation:(NSUInteger)operation fraction:(CGFloat)fraction
    respectFlipped:(BOOL)respectFlipped hints:(NSDictionary *)hints;
- (CGImageRef)CGImageForProposedRect:(NSRect *)rect
                             context:(NSGraphicsContext *)context
                               hints:(NSDictionary *)hints;
@end

@interface NSBitmapImageRep : NSImageRep {
@private
    unsigned int _bytesPerRow;
    struct { unsigned int bitsPerPixel:8; unsigned int isPlanar:1;
        unsigned int explicitPlanes:1; unsigned int imageSourceIsIndexed:1;
        unsigned int dataLoaded:1; unsigned int colorModel:4;
        unsigned int tierTwoInfoIsLoaded:1; unsigned int respectO:1;
        unsigned int compressionFactor:14; unsigned int imageNumber:8;
        unsigned int bitmapFormat:3; unsigned int cgImageIsPrimary:1;
        unsigned int compression:20; } _moreRepFlags;
    id _backing;
    NSMutableData *_mutableDataBacking;
    NSMutableArray *_previousMutableDataBackings;
    NSMutableDictionary *_properties;
    NSData *_tiffData;
}
+ (instancetype)imageRepWithData:(NSData *)data;
+ (NSArray *)imageRepsWithData:(NSData *)data;
- (instancetype)initWithBitmapDataPlanes:(unsigned char **)planes
                              pixelsWide:(NSInteger)wide pixelsHigh:(NSInteger)high
                            bitsPerSample:(NSInteger)sample samplesPerPixel:(NSInteger)samples
                                hasAlpha:(BOOL)alpha isPlanar:(BOOL)planar
                         colorSpaceName:(NSString *)name bytesPerRow:(NSInteger)row
                            bitsPerPixel:(NSInteger)pixel;
- (instancetype)initWithBitmapDataPlanes:(unsigned char **)planes
                              pixelsWide:(NSInteger)wide pixelsHigh:(NSInteger)high
                            bitsPerSample:(NSInteger)sample samplesPerPixel:(NSInteger)samples
                                hasAlpha:(BOOL)alpha isPlanar:(BOOL)planar
                         colorSpaceName:(NSString *)name bitmapFormat:(NSUInteger)format
                            bytesPerRow:(NSInteger)row bitsPerPixel:(NSInteger)pixel;
- (instancetype)initWithCGImage:(CGImageRef)image;
@property (readonly) unsigned char *bitmapData;
@property (readonly, getter=isPlanar) BOOL planar;
@property (readonly) NSInteger samplesPerPixel;
@property (readonly) NSInteger bitsPerPixel;
@property (readonly) NSInteger bytesPerRow;
@property (readonly) NSUInteger bitmapFormat;
@property (readonly) CGImageRef CGImage;
- (void)setProperty:(NSString *)property withValue:(id)value;
- (void)setProperty:(NSString *)property value:(id)value;
- (id)valueForProperty:(NSString *)property;
@end

@interface NSCGImageRep : NSImageRep {
@private
    CGImageRef _cgImage;
}
- (instancetype)initWithCGImage:(CGImageRef)image;
@property (readonly) CGImageRef CGImage;
@end

@interface NSCachedImageRep : NSImageRep {
@private
    NSPoint _origin;
    id _window;
    signed char _paramsComputed;
}
- (instancetype)initWithSize:(NSSize)size depth:(int)depth
                    separate:(BOOL)separate alpha:(BOOL)alpha;
- (instancetype)initWithWindow:(id)window rect:(NSRect)rect;
@property (readonly) NSRect rect;
@property (readonly) id window;
@end

@interface NSCustomImageRep : NSImageRep {
@private
    unsigned int _reserved;
    SEL _drawMethod;
    __weak id _drawObject;
}
- (instancetype)initWithDrawSelector:(SEL)selector delegate:(id)delegate;
- (instancetype)initWithSize:(NSSize)size drawHandler:(void (^)(void))handler;
- (instancetype)initWithSize:(NSSize)size flipped:(BOOL)flipped
                drawHandler:(void (^)(void))handler;
- (instancetype)initWithSize:(NSSize)size flipped:(BOOL)flipped
              drawingHandler:(void (^)(NSRect))handler;
@property (readonly) SEL drawSelector;
@property (readonly, weak) id delegate;
@property (nonatomic) BOOL flipped;
@end

@interface NSPDFImageRep : NSImageRep {
@private
    NSData *_pdfData;
    id _private;
}
+ (BOOL)canInitWithData:(NSData *)data;
+ (instancetype)imageRepWithData:(NSData *)data;
- (instancetype)initWithData:(NSData *)data;
@property (readonly) NSData *PDFRepresentation;
@property (readonly) NSRect bounds;
@property NSInteger currentPage;
@property (readonly) NSInteger pageCount;
@end

@interface NSEPSImageRep : NSImageRep {
@private
    NSPoint _bBoxOrigin;
    NSData *_epsData;
    NSPDFImageRep *_pdfImageRep;
}
+ (BOOL)canInitWithData:(NSData *)data;
+ (instancetype)imageRepWithData:(NSData *)data;
- (instancetype)initWithData:(NSData *)data;
@property (readonly) NSRect boundingBox;
@property (readonly, copy) NSData *EPSRepresentation;
@end

@interface NSPICTImageRep : NSImageRep {
@private
    CGImageRef _img;
    NSPoint _pictOrigin;
    NSData *_pictData;
    NSImageRep *_imageRep;
    NSUInteger _pictOffset;
}
+ (BOOL)canInitWithData:(NSData *)data;
+ (instancetype)imageRepWithData:(NSData *)data;
- (instancetype)initWithData:(NSData *)data;
@property (readonly, copy) NSData *PICTRepresentation;
@property (readonly) NSRect boundingBox;
@end
