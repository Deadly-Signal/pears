// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenGLLayer.h>
#import <AppKit/NSView.h>
#import <AppKit/NSOpenGLContext.h>
#import <AppKit/NSOpenGLPixelFormat.h>
#import <objc/runtime.h>

@implementation NSOpenGLLayer

- (NSView *)view { return objc_getAssociatedObject(self, _cmd); }
- (void)setView:(NSView *)view
{
    objc_setAssociatedObject(self, @selector(view), view, OBJC_ASSOCIATION_ASSIGN);
}

- (NSOpenGLPixelFormat *)openGLPixelFormat
{
    return objc_getAssociatedObject(self, _cmd);
}
- (void)setOpenGLPixelFormat:(NSOpenGLPixelFormat *)format
{
    objc_setAssociatedObject(self, @selector(openGLPixelFormat), format,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSOpenGLContext *)openGLContext
{
    return objc_getAssociatedObject(self, _cmd);
}
- (void)setOpenGLContext:(NSOpenGLContext *)context
{
    objc_setAssociatedObject(self, @selector(openGLContext), context,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)canDrawInCGLContext:(struct _CGLContextObject *)context pixelFormat:(struct _CGLPixelFormatObject *)pixelFormat forLayerTime:(double)time displayTime:(const void *)displayTime
{
    (void)context;
    (void)pixelFormat;
    (void)time;
    (void)displayTime;
    return YES;
}

- (void)drawInCGLContext:(struct _CGLContextObject *)context pixelFormat:(struct _CGLPixelFormatObject *)pixelFormat forLayerTime:(double)time displayTime:(const void *)displayTime
{
    // TODO: Preserve the superclass drawable setup, then provide an app draw hook.
    (void)context;
    (void)pixelFormat;
    (void)time;
    (void)displayTime;
}

- (void)drawInOpenGLContext:(NSOpenGLContext *)context pixelFormat:(NSOpenGLPixelFormat *)pixelFormat forLayerTime:(double)time displayTime:(const void *)displayTime
{
    // TODO: Match the SDK CVTimeStamp signature once the staged CoreVideo
    // headers are available to this framework slice.
    (void)context;
    (void)pixelFormat;
    (void)time;
    (void)displayTime;
}

- (NSOpenGLContext *)openGLContextForPixelFormat:(NSOpenGLPixelFormat *)pixelFormat
{
    NSOpenGLContext *context = self.openGLContext;
    if (context == nil || context.pixelFormat.CGLPixelFormatObj !=
                              pixelFormat.CGLPixelFormatObj) {
        context = [[NSOpenGLContext alloc] initWithFormat:pixelFormat shareContext:nil];
        self.openGLContext = context;
    }
    return context;
}

- (void)display
{
#if PEARS_HAS_CAOPENGL_LAYER
    [super display];
#endif
}
- (void)NS_suggestedContentsScaleDidChange
{
#if PEARS_HAS_CAOPENGL_LAYER
    [self setNeedsDisplay];
#endif
}
@end
