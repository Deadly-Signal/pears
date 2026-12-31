// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

#if __has_include(<QuartzCore/CALayer.h>)
#import <QuartzCore/CALayer.h>
#define PEARS_HAS_CAOPENGL_LAYER 1
#else
@class CALayer;
#endif

@class NSView, NSOpenGLContext, NSOpenGLPixelFormat;
struct _CGLContextObject;
struct _CGLPixelFormatObject;

#if PEARS_HAS_CAOPENGL_LAYER
// CAOpenGLLayer is supplied by QuartzCore on supported systems.
@interface CAOpenGLLayer : CALayer
- (BOOL)canDrawInCGLContext:(struct _CGLContextObject *)context pixelFormat:(struct _CGLPixelFormatObject *)pixelFormat forLayerTime:(double)time displayTime:(const void *)displayTime;
- (void)drawInCGLContext:(struct _CGLContextObject *)context pixelFormat:(struct _CGLPixelFormatObject *)pixelFormat forLayerTime:(double)time displayTime:(const void *)displayTime;
- (void)drawInOpenGLContext:(NSOpenGLContext *)context pixelFormat:(NSOpenGLPixelFormat *)pixelFormat forLayerTime:(double)time displayTime:(const void *)displayTime;
- (NSOpenGLContext *)openGLContextForPixelFormat:(NSOpenGLPixelFormat *)pixelFormat;
@end
#define PEARS_NSOPENGL_LAYER_SUPERCLASS CAOpenGLLayer
#else
// This SDK does not supply QuartzCore headers, so the NSObject fallback keeps
// the AppKit surface buildable without claiming CAOpenGLLayer compatibility.
#define PEARS_NSOPENGL_LAYER_SUPERCLASS NSObject
#endif

@interface NSOpenGLLayer : PEARS_NSOPENGL_LAYER_SUPERCLASS {
}
@property (weak) NSView *view;
@property (retain) NSOpenGLPixelFormat *openGLPixelFormat;
@property (retain) NSOpenGLContext *openGLContext;
- (BOOL)canDrawInCGLContext:(struct _CGLContextObject *)context pixelFormat:(struct _CGLPixelFormatObject *)pixelFormat forLayerTime:(double)time displayTime:(const void *)displayTime;
- (void)drawInCGLContext:(struct _CGLContextObject *)context pixelFormat:(struct _CGLPixelFormatObject *)pixelFormat forLayerTime:(double)time displayTime:(const void *)displayTime;
@end
