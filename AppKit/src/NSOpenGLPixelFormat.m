// SPDX-License-Identifier: MIT
#import <AppKit/NSOpenGLPixelFormat.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <stdlib.h>

static const void *NSOpenGLPixelFormatAttributesKey =
    &NSOpenGLPixelFormatAttributesKey;
static const int NSOpenGLCGLVirtualScreenCountAttribute = 128;
static const NSUInteger NSOpenGLMaximumAttributeCount = 4096;

typedef int NSOpenGLCGLResult;
typedef NSOpenGLCGLResult (*NSOpenGLChoosePixelFormatFn)(
    const NSOpenGLPixelFormatAttribute *, struct _CGLPixelFormatObject **, int *);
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
    NSOpenGLPixelFormatAttribute defaults[] = { NSOpenGLPFAAccelerated,
                                                NSOpenGLPFADoubleBuffer, 0 };
    const NSOpenGLPixelFormatAttribute *source = attributes != NULL ? attributes : defaults;
    NSMutableArray *storedAttributes = [NSMutableArray array];
    NSUInteger attributeCount = 0;
    while (attributeCount < NSOpenGLMaximumAttributeCount && source[attributeCount] != 0) {
        [storedAttributes addObject:@(source[attributeCount])];
        ++attributeCount;
    }
    if (attributeCount == NSOpenGLMaximumAttributeCount)
        return self;
    objc_setAssociatedObject(self, NSOpenGLPixelFormatAttributesKey,
                             [storedAttributes copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSOpenGLChoosePixelFormatFn choose =
        (NSOpenGLChoosePixelFormatFn)dlsym(RTLD_DEFAULT, "CGLChoosePixelFormat");
    if (choose == NULL)
        return self;
    int count = 0;
    if (choose(source, &_CGLPixelFormat, &count) != 0)
        _CGLPixelFormat = NULL;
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
    if (_CGLPixelFormat == NULL)
        return 0;
    int count = 0;
    NSOpenGLGetPixelFormatValuesFn getValues =
        (NSOpenGLGetPixelFormatValuesFn)dlsym(RTLD_DEFAULT, "CGLDescribePixelFormat");
    if (getValues != NULL) {
        getValues(_CGLPixelFormat, 0, NSOpenGLCGLVirtualScreenCountAttribute, &count);
        if (count > 0)
            return count;
    }
    // Older CGL shims do not report the count; a valid format still has its
    // default screen for callers that only need a safe iteration bound.
    return 1;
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
    return objc_getAssociatedObject(self, NSOpenGLPixelFormatAttributesKey) ?: @[];
}

- (void)setAttributes:(NSArray *)attributes
{
    NSMutableArray *storedAttributes = [NSMutableArray array];
    NSUInteger count = [attributes count];
    if (count >= NSOpenGLMaximumAttributeCount)
        return;
    NSOpenGLPixelFormatAttribute *raw =
        calloc(count + 1, sizeof(NSOpenGLPixelFormatAttribute));
    if (raw == NULL)
        return;
    for (NSUInteger index = 0; index < count; ++index) {
        id value = [attributes objectAtIndex:index];
        if (![value respondsToSelector:@selector(unsignedIntValue)]) {
            free(raw);
            return;
        }
        NSOpenGLPixelFormatAttribute attribute = [value unsignedIntValue];
        if (attribute == 0) {
            free(raw);
            return;
        }
        raw[index] = attribute;
        [storedAttributes addObject:@(attribute)];
    }

    NSOpenGLChoosePixelFormatFn choose =
        (NSOpenGLChoosePixelFormatFn)dlsym(RTLD_DEFAULT, "CGLChoosePixelFormat");
    struct _CGLPixelFormatObject *replacement = NULL;
    int formatCount = 0;
    if (choose == NULL ||
        choose(raw, &replacement, &formatCount) != 0 ||
        replacement == NULL) {
        free(raw);
        return;
    }
    free(raw);

    NSOpenGLReleasePixelFormatFn releaseFormat =
        (NSOpenGLReleasePixelFormatFn)dlsym(RTLD_DEFAULT, "CGLReleasePixelFormat");
    if (_CGLPixelFormat != NULL && releaseFormat != NULL)
        (void)releaseFormat(_CGLPixelFormat);
    _CGLPixelFormat = replacement;
    objc_setAssociatedObject(self, NSOpenGLPixelFormatAttributesKey,
                             [storedAttributes copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:[self attributes] forKey:@"NSOpenGLPixelFormatAttributes"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSArray *attributes = [coder decodeObjectForKey:@"NSOpenGLPixelFormatAttributes"];
    if (![attributes isKindOfClass:[NSArray class]])
        return [self init];
    NSUInteger count = [attributes count];
    if (count >= NSOpenGLMaximumAttributeCount)
        return [self init];
    NSOpenGLPixelFormatAttribute *raw =
        calloc(count + 1, sizeof(NSOpenGLPixelFormatAttribute));
    if (raw == NULL)
        return [self init];
    for (NSUInteger index = 0; index < count; ++index) {
        id value = [attributes objectAtIndex:index];
        if (![value respondsToSelector:@selector(unsignedIntValue)] ||
            [value unsignedIntValue] == 0) {
            free(raw);
            return [self init];
        }
        raw[index] = [value unsignedIntValue];
    }
    self = [self initWithAttributes:raw];
    free(raw);
    return self;
}
@end
