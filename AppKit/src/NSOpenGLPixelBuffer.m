// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenGLPixelBuffer.h>
#import <dlfcn.h>

typedef int (*NSOpenGLCreatePBufferFn)(int, int, unsigned int, unsigned int, int,
                                       struct _CGLPBufferObject **);
typedef int (*NSOpenGLDestroyPBufferFn)(struct _CGLPBufferObject *);
typedef int (*NSOpenGLRetainPBufferFn)(struct _CGLPBufferObject *);
typedef int (*NSOpenGLGetPBufferFn)(struct _CGLPBufferObject *, int *, int *,
                                    unsigned int *, unsigned int *, int *);

@implementation NSOpenGLPixelBuffer
+ (instancetype)openGLPixelBufferWithCGLPBufferObj:(struct _CGLPBufferObject *)object
{
    return [[self alloc] initWithCGLPBufferObj:object];
}

- (instancetype)initWithCGLPBufferObj:(struct _CGLPBufferObject *)object
{
    self = [super init];
    if (self != nil) {
        _CGLPBuffer = object;
        NSOpenGLRetainPBufferFn retainBuffer =
            (NSOpenGLRetainPBufferFn)dlsym(RTLD_DEFAULT, "CGLRetainPBuffer");
        if (_CGLPBuffer != NULL && retainBuffer != NULL)
            (void)retainBuffer(_CGLPBuffer);
    }
    return self;
}

- (instancetype)initWithTextureTarget:(unsigned int)target textureInternalFormat:(unsigned int)format textureMaxMipMapLevel:(int)level pixelsWide:(int)wide pixelsHigh:(int)high
{
    self = [super init];
    if (self == nil)
        return nil;
    NSOpenGLCreatePBufferFn create =
        (NSOpenGLCreatePBufferFn)dlsym(RTLD_DEFAULT, "CGLCreatePBuffer");
    if (create != NULL && wide > 0 && high > 0)
        (void)create(wide, high, target, format, level, &_CGLPBuffer);
    return self;
}

- (void)dealloc
{
    NSOpenGLDestroyPBufferFn destroy =
        (NSOpenGLDestroyPBufferFn)dlsym(RTLD_DEFAULT, "CGLReleasePBuffer");
    if (_CGLPBuffer != NULL && destroy != NULL)
        (void)destroy(_CGLPBuffer);
}

- (struct _CGLPBufferObject *)CGLPBufferObj { return _CGLPBuffer; }

- (int)pixelsWide
{
    int wide = 0, high = 0, level = 0;
    unsigned int target = 0, format = 0;
    NSOpenGLGetPBufferFn get =
        (NSOpenGLGetPBufferFn)dlsym(RTLD_DEFAULT, "CGLGetPBuffer");
    if (_CGLPBuffer != NULL && get != NULL)
        (void)get(_CGLPBuffer, &wide, &high, &target, &format, &level);
    return wide;
}

- (int)pixelsHigh
{
    int wide = 0, high = 0, level = 0;
    unsigned int target = 0, format = 0;
    NSOpenGLGetPBufferFn get =
        (NSOpenGLGetPBufferFn)dlsym(RTLD_DEFAULT, "CGLGetPBuffer");
    if (_CGLPBuffer != NULL && get != NULL)
        (void)get(_CGLPBuffer, &wide, &high, &target, &format, &level);
    return high;
}

- (unsigned int)textureTarget
{
    int wide = 0, high = 0, level = 0;
    unsigned int target = 0, format = 0;
    NSOpenGLGetPBufferFn get =
        (NSOpenGLGetPBufferFn)dlsym(RTLD_DEFAULT, "CGLGetPBuffer");
    if (_CGLPBuffer != NULL && get != NULL)
        (void)get(_CGLPBuffer, &wide, &high, &target, &format, &level);
    return target;
}

- (unsigned int)textureInternalFormat
{
    int wide = 0, high = 0, level = 0;
    unsigned int target = 0, format = 0;
    NSOpenGLGetPBufferFn get =
        (NSOpenGLGetPBufferFn)dlsym(RTLD_DEFAULT, "CGLGetPBuffer");
    if (_CGLPBuffer != NULL && get != NULL)
        (void)get(_CGLPBuffer, &wide, &high, &target, &format, &level);
    return format;
}

- (int)textureMaxMipMapLevel
{
    int wide = 0, high = 0, level = 0;
    unsigned int target = 0, format = 0;
    NSOpenGLGetPBufferFn get =
        (NSOpenGLGetPBufferFn)dlsym(RTLD_DEFAULT, "CGLGetPBuffer");
    if (_CGLPBuffer != NULL && get != NULL)
        (void)get(_CGLPBuffer, &wide, &high, &target, &format, &level);
    return level;
}
@end
