// SPDX-License-Identifier: MIT
#import <AppKit/NSWTUITextPreview.h>
#import <math.h>
@implementation _NSWTUITextPreview
- (instancetype)initWithSnapshotImage:(CGImageRef)image presentationFrame:(CGRect)frame { return [self initWithSnapshotImage:image presentationFrame:frame backgroundColor:NULL clippingPath:NULL scale:1.0]; }
- (instancetype)initWithSnapshotImage:(CGImageRef)image presentationFrame:(CGRect)frame backgroundColor:(CGColorRef)color clippingPath:(CGPathRef)path scale:(double)scale
{
    self = [super init];
    if (self) { _previewImage = image ? CGImageRetain(image) : NULL; _backgroundColor = color ? CGColorRetain(color) : NULL; _clippingPath = path ? CGPathRetain(path) : NULL; _presentationFrame = frame; _scale = isfinite(scale) && scale > 0.0 ? scale : 1.0; }
    return self;
}
- (CGImageRef)previewImage { return _previewImage; }
- (void)setPreviewImage:(CGImageRef)value { if (_previewImage == value) return; if (_previewImage) CGImageRelease(_previewImage); _previewImage = value ? CGImageRetain(value) : NULL; }
- (CGRect)presentationFrame { return _presentationFrame; }
- (void)setPresentationFrame:(CGRect)value { _presentationFrame = value; }
- (CGColorRef)backgroundColor { return _backgroundColor; }
- (void)setBackgroundColor:(CGColorRef)value { if (_backgroundColor == value) return; if (_backgroundColor) CGColorRelease(_backgroundColor); _backgroundColor = value ? CGColorRetain(value) : NULL; }
- (CGPathRef)clippingPath { return _clippingPath; }
- (void)setClippingPath:(CGPathRef)value { if (_clippingPath == value) return; if (_clippingPath) CGPathRelease(_clippingPath); _clippingPath = value ? CGPathRetain(value) : NULL; }
- (double)scale { return _scale; }
- (void)setScale:(double)value { _scale = isfinite(value) && value > 0.0 ? value : 1.0; }
- (void)dealloc { if (_previewImage) CGImageRelease(_previewImage); if (_backgroundColor) CGColorRelease(_backgroundColor); if (_clippingPath) CGPathRelease(_clippingPath); }
@end
