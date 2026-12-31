// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenGLPixelFormat.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <dlfcn.h>

typedef int NSOpenGLCGLResult;
typedef NSOpenGLCGLResult (*NSOpenGLChoosePixelFormatFn)(
    const NSOpenGLPixelFormatAttribute *, int,
    struct _CGLPixelFormatObject **, int *);
typedef NSOpenGLCGLResult (*NSOpenGLReleasePixelFormatFn)(
    struct _CGLPixelFormatObject *);
typedef NSOpenGLCGLResult (*NSOpenGLRetainPixelFormatFn)(
    struct _CGLPixelFormatObject *);
typedef void (*NSOpenGLGetPixelFormatValuesFn)(
    struct _CGLPixelFormatObject *, int, unsigned int, int *);

@implementation NSOpenGLPixelFormat

+ (instancetype)openGLPixelFormatWithCGLPixelFormatObj:(struct _CGLPixelFormatObject *)object
{
    return [[self alloc] initWithCGLPixelFormatObj:object];
}

- (instancetype)init
{
    return [self initWithAttributes:NULL];
}

- (instancetype)initWithAttributes:(const NSOpenGLPixelFormatAttribute *)attributes
{
    self = [super init];
    if (self == nil)
        return nil;
    NSOpenGLChoosePixelFormatFn choose =
        (NSOpenGLChoosePixelFormatFn)dlsym(RTLD_DEFAULT, "CGLChoosePixelFormat");
    if (choose == NULL)
        return self;
    NSOpenGLPixelFormatAttribute defaults[] = { NSOpenGLPFAAccelerated,
                                                NSOpenGLPFADoubleBuffer, 0 };
    int count = 0;
    (void)choose(attributes != NULL ? attributes : defaults, 0,
                 &_CGLPixelFormat, &count);
    return self;
}

- (instancetype)initWithCGLPixelFormatObj:(struct _CGLPixelFormatObject *)object
{
    self = [super init];
    if (self != nil) {
        _CGLPixelFormat = object;
        NSOpenGLRetainPixelFormatFn retainFormat =
            (NSOpenGLRetainPixelFormatFn)dlsym(RTLD_DEFAULT, "CGLRetainPixelFormat");
        if (_CGLPixelFormat != NULL && retainFormat != NULL)
            (void)retainFormat(_CGLPixelFormat);
    }
    return self;
}

- (instancetype)initWithData:(NSData *)data
{
    if (data == nil || [data length] < sizeof(NSOpenGLPixelFormatAttribute))
        return [self init];
    NSUInteger length = [data length];
    if (length % sizeof(NSOpenGLPixelFormatAttribute) != 0)
        return [self init];
    const NSOpenGLPixelFormatAttribute *attributes =
        (const NSOpenGLPixelFormatAttribute *)[data bytes];
    NSUInteger count = length / sizeof(*attributes);
    if (attributes[count - 1] != 0)
        return [self init];
    return [self initWithAttributes:attributes];
}

- (void)dealloc
{
    NSOpenGLReleasePixelFormatFn releaseFormat =
        (NSOpenGLReleasePixelFormatFn)dlsym(RTLD_DEFAULT, "CGLReleasePixelFormat");
    if (_CGLPixelFormat != NULL && releaseFormat != NULL)
        (void)releaseFormat(_CGLPixelFormat);
}

- (struct _CGLPixelFormatObject *)CGLPixelFormatObj
{
    return _CGLPixelFormat;
}

- (int)numberOfVirtualScreens
{
    // TODO: Query the live CGL renderer topology instead of treating a valid
    // pixel format as a single-screen format.
    return _CGLPixelFormat != NULL ? 1 : 0;
}

- (void)getValues:(int *)values forAttribute:(NSOpenGLPixelFormatAttribute)attribute forVirtualScreen:(int)screen
{
    if (values == NULL)
        return;
    *values = 0;
    NSOpenGLGetPixelFormatValuesFn getValues =
        (NSOpenGLGetPixelFormatValuesFn)dlsym(RTLD_DEFAULT, "CGLDescribePixelFormat");
    if (_CGLPixelFormat != NULL && getValues != NULL)
        getValues(_CGLPixelFormat, screen, attribute, values);
}

- (NSArray *)attributes
{
    // TODO: Retain and return the exact attribute list without changing ivar ABI.
    return @[];
}

- (void)setAttributes:(NSArray *)attributes
{
    // TODO: Rebuild the CGL format while preserving the public object identity.
    (void)attributes;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    // TODO: Encode a stable attribute representation for archive round trips.
    (void)coder;
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    (void)coder;
    return [self init];
}
@end
