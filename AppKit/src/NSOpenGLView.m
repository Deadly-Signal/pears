// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenGLView.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

@implementation NSOpenGLView
+ (NSOpenGLPixelFormat *)defaultPixelFormat
{
    static const NSOpenGLPixelFormatAttribute attributes[] = {
        NSOpenGLPFAAccelerated, NSOpenGLPFADoubleBuffer,
        NSOpenGLPFAColorSize, 24, NSOpenGLPFADepthSize, 16, 0
    };
    return [[NSOpenGLPixelFormat alloc] initWithAttributes:attributes];
}

- (instancetype)initWithFrame:(NSRect)frame
{
    return [self initWithFrame:frame pixelFormat:[[self class] defaultPixelFormat]];
}

- (instancetype)initWithFrame:(NSRect)frame pixelFormat:(NSOpenGLPixelFormat *)format
{
    self = [super initWithFrame:frame];
    if (self == nil)
        return nil;
    _pixelFormat = format;
    _openGLContext = [[NSOpenGLContext alloc] initWithFormat:format shareContext:nil];
    [_openGLContext setView:self];
    return self;
}

- (void)dealloc
{
    [_openGLContext clearDrawable];
}

- (NSOpenGLContext *)openGLContext { return _openGLContext; }

- (void)setOpenGLContext:(NSOpenGLContext *)context
{
    if (_openGLContext == context)
        return;
    [_openGLContext clearDrawable];
    _openGLContext = context;
    [_openGLContext setView:self];
}

- (NSOpenGLPixelFormat *)pixelFormat { return _pixelFormat; }

- (void)setPixelFormat:(NSOpenGLPixelFormat *)format
{
    if (_pixelFormat == format)
        return;
    _pixelFormat = format;
    [self setOpenGLContext:[[NSOpenGLContext alloc] initWithFormat:format shareContext:nil]];
}

- (void)prepareOpenGL
{
    // TODO: Invoke the overridable preparation hook after the drawable exists.
}
- (signed char)wantsBestResolutionOpenGLSurface
{
    return [objc_getAssociatedObject(self, _cmd) charValue];
}
- (void)setWantsBestResolutionOpenGLSurface:(signed char)value
{
    objc_setAssociatedObject(self, @selector(wantsBestResolutionOpenGLSurface),
                             @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (signed char)wantsExtendedDynamicRangeOpenGLSurface
{
    return [objc_getAssociatedObject(self, _cmd) charValue];
}
- (void)setWantsExtendedDynamicRangeOpenGLSurface:(signed char)value
{
    objc_setAssociatedObject(self, @selector(wantsExtendedDynamicRangeOpenGLSurface),
                             @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)drawRect:(NSRect)dirtyRect
{
    // TODO: Route drawing through the current context and flush on completion.
    (void)dirtyRect;
}
- (void)reshape { [self update]; }
- (void)update { [_openGLContext update]; }
- (void)clearGLContext { [self setOpenGLContext:nil]; }
@end
