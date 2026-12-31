// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSLock.h>
#import <AppKit/NSOpenGLPixelFormat.h>

@class NSView;
struct _CGLContextObject;

typedef unsigned int NSOpenGLContextParameter;
enum {
    NSOpenGLCPSwapRectangle = 200,
    NSOpenGLCPSwapRectangleEnable = 201,
    NSOpenGLCPRasterizationEnable = 221,
    NSOpenGLCPSwapInterval = 222,
    NSOpenGLCPSurfaceOrder = 235,
    NSOpenGLCPSurfaceOpacity = 236,
    NSOpenGLCPSurfaceBackingSize = 304,
    NSOpenGLCPSurface = 301
};

@interface NSOpenGLContext : NSObject <NSLocking> {
@private
    __weak NSView *_view;
    struct _CGLContextObject *cglcontext;
}
+ (NSOpenGLContext *)currentContext;
- (instancetype)initWithFormat:(NSOpenGLPixelFormat *)format shareContext:(NSOpenGLContext *)share;
- (instancetype)initWithCGLContextObj:(struct _CGLContextObject *)context;
- (NSOpenGLPixelFormat *)pixelFormat;
- (NSView *)view;
- (void)setView:(NSView *)view;
- (void)clearDrawable;
- (void)update;
- (void)makeCurrentContext;
+ (void)clearCurrentContext;
- (void)flushBuffer;
- (void)setValues:(const int *)values forParameter:(NSOpenGLContextParameter)parameter;
- (void)getValues:(int *)values forParameter:(NSOpenGLContextParameter)parameter;
- (void)lock;
- (void)unlock;
@end
