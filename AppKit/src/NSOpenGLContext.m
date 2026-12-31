// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenGLContext.h>
#import <dlfcn.h>

typedef int NSOpenGLCGLResult;
typedef NSOpenGLCGLResult (*NSOpenGLCreateContextFn)(
    struct _CGLPixelFormatObject *, struct _CGLContextObject *,
    struct _CGLContextObject **);
typedef NSOpenGLCGLResult (*NSOpenGLRetainContextFn)(struct _CGLContextObject *);
typedef NSOpenGLCGLResult (*NSOpenGLReleaseContextFn)(struct _CGLContextObject *);
typedef NSOpenGLCGLResult (*NSOpenGLSetCurrentContextFn)(struct _CGLContextObject *);
typedef struct _CGLContextObject *(*NSOpenGLGetCurrentContextFn)(void);
typedef struct _CGLPixelFormatObject *(*NSOpenGLGetPixelFormatFn)(struct _CGLContextObject *);
typedef NSOpenGLCGLResult (*NSOpenGLFlushDrawableFn)(struct _CGLContextObject *);
typedef NSOpenGLCGLResult (*NSOpenGLSetParameterFn)(struct _CGLContextObject *,
                                                    int, const int *);
typedef NSOpenGLCGLResult (*NSOpenGLGetParameterFn)(struct _CGLContextObject *,
                                                    int, int *);
typedef NSOpenGLCGLResult (*NSOpenGLLockContextFn)(struct _CGLContextObject *);

@implementation NSOpenGLContext

+ (NSOpenGLContext *)currentContext
{
    NSOpenGLGetCurrentContextFn get =
        (NSOpenGLGetCurrentContextFn)dlsym(RTLD_DEFAULT, "CGLGetCurrentContext");
    struct _CGLContextObject *context = get != NULL ? get() : NULL;
    return context != NULL ? [[self alloc] initWithCGLContextObj:context] : nil;
}

- (instancetype)initWithFormat:(NSOpenGLPixelFormat *)format shareContext:(NSOpenGLContext *)share
{
    self = [super init];
    if (self == nil)
        return nil;
    NSOpenGLCreateContextFn create =
        (NSOpenGLCreateContextFn)dlsym(RTLD_DEFAULT, "CGLCreateContext");
    if (format != nil && create != NULL)
        (void)create([format CGLPixelFormatObj], share != nil ? share->cglcontext : NULL,
                     &cglcontext);
    return self;
}

- (instancetype)initWithCGLContextObj:(struct _CGLContextObject *)context
{
    self = [super init];
    if (self != nil) {
        cglcontext = context;
        NSOpenGLRetainContextFn retainContext =
            (NSOpenGLRetainContextFn)dlsym(RTLD_DEFAULT, "CGLRetainContext");
        if (cglcontext != NULL && retainContext != NULL)
            (void)retainContext(cglcontext);
    }
    return self;
}

- (void)dealloc
{
    NSOpenGLReleaseContextFn releaseContext =
        (NSOpenGLReleaseContextFn)dlsym(RTLD_DEFAULT, "CGLReleaseContext");
    if (cglcontext != NULL && releaseContext != NULL)
        (void)releaseContext(cglcontext);
}

- (NSOpenGLPixelFormat *)pixelFormat
{
    NSOpenGLGetPixelFormatFn get =
        (NSOpenGLGetPixelFormatFn)dlsym(RTLD_DEFAULT, "CGLGetPixelFormat");
    struct _CGLPixelFormatObject *format =
        cglcontext != NULL && get != NULL ? get(cglcontext) : NULL;
    if (format == NULL)
        return nil;
    return [[NSOpenGLPixelFormat alloc] initWithCGLPixelFormatObj:format];
}

- (NSView *)view { return _view; }
- (void)setView:(NSView *)view
{
    if (_view == view)
        return;
    _view = view;
    [self update];
}
- (void)clearDrawable { _view = nil; }
- (void)update
{
    // TODO: CGLSetSurface requires the WindowServer surface identifier, which
    // this build cannot obtain from NSView's current public adapter.
}

- (void)makeCurrentContext
{
    NSOpenGLSetCurrentContextFn set =
        (NSOpenGLSetCurrentContextFn)dlsym(RTLD_DEFAULT, "CGLSetCurrentContext");
    if (set != NULL)
        (void)set(cglcontext);
}

+ (void)clearCurrentContext
{
    NSOpenGLSetCurrentContextFn set =
        (NSOpenGLSetCurrentContextFn)dlsym(RTLD_DEFAULT, "CGLSetCurrentContext");
    if (set != NULL)
        (void)set(NULL);
}

- (void)flushBuffer
{
    NSOpenGLFlushDrawableFn flush =
        (NSOpenGLFlushDrawableFn)dlsym(RTLD_DEFAULT, "CGLFlushDrawable");
    if (cglcontext != NULL && flush != NULL)
        (void)flush(cglcontext);
}

- (void)setValues:(const int *)values forParameter:(NSOpenGLContextParameter)parameter
{
    NSOpenGLSetParameterFn set =
        (NSOpenGLSetParameterFn)dlsym(RTLD_DEFAULT, "CGLSetParameter");
    if (values != NULL && cglcontext != NULL && set != NULL)
        (void)set(cglcontext, (int)parameter, values);
}

- (void)getValues:(int *)values forParameter:(NSOpenGLContextParameter)parameter
{
    if (values == NULL)
        return;
    *values = 0;
    NSOpenGLGetParameterFn get =
        (NSOpenGLGetParameterFn)dlsym(RTLD_DEFAULT, "CGLGetParameter");
    if (cglcontext != NULL && get != NULL)
        (void)get(cglcontext, (int)parameter, values);
}

- (void)lock
{
    NSOpenGLLockContextFn lockContext =
        (NSOpenGLLockContextFn)dlsym(RTLD_DEFAULT, "CGLLockContext");
    if (cglcontext != NULL && lockContext != NULL)
        (void)lockContext(cglcontext);
}
- (void)unlock
{
    NSOpenGLLockContextFn unlockContext =
        (NSOpenGLLockContextFn)dlsym(RTLD_DEFAULT, "CGLUnlockContext");
    if (cglcontext != NULL && unlockContext != NULL)
        (void)unlockContext(cglcontext);
}
@end
