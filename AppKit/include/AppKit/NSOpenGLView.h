// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <AppKit/NSOpenGLContext.h>
#import <AppKit/NSOpenGLPixelFormat.h>

@interface NSOpenGLView : NSView {
@private
    NSOpenGLContext *_openGLContext;
    NSOpenGLPixelFormat *_pixelFormat;
}
@property signed char wantsBestResolutionOpenGLSurface;
@property signed char wantsExtendedDynamicRangeOpenGLSurface;
+ (NSOpenGLPixelFormat *)defaultPixelFormat;
- (instancetype)initWithFrame:(NSRect)frame;
- (instancetype)initWithFrame:(NSRect)frame pixelFormat:(NSOpenGLPixelFormat *)format;
- (NSOpenGLContext *)openGLContext;
- (void)setOpenGLContext:(NSOpenGLContext *)context;
- (NSOpenGLPixelFormat *)pixelFormat;
- (void)setPixelFormat:(NSOpenGLPixelFormat *)format;
- (void)prepareOpenGL;
- (void)drawRect:(NSRect)dirtyRect;
- (void)reshape;
- (void)update;
- (void)clearGLContext;
@end
