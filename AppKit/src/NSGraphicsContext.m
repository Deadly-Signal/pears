// SPDX-License-Identifier: MIT
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSValue.h>
#import <objc/runtime.h>

#include <pthread.h>

static pthread_key_t NSGraphicsContextCurrentKey;
static pthread_once_t NSGraphicsContextCurrentKeyOnce = PTHREAD_ONCE_INIT;
static int NSGraphicsContextKeyReady;
static char NSGraphicsContextCGContextKey;

// pthread TLS has no ARC ownership semantics, so retain the Objective-C object
// when storing it and transfer that ownership back in the thread destructor.
static void NSGraphicsContextReleaseThreadValue(void *value)
{
    if (value != NULL)
        (void)(__bridge_transfer id)value;
}

static void NSGraphicsContextCreateThreadKey(void)
{
    NSGraphicsContextKeyReady =
        pthread_key_create(&NSGraphicsContextCurrentKey, NSGraphicsContextReleaseThreadValue) == 0;
}

@implementation NSGraphicsContext

- (instancetype)initWithCGContext:(CGContextRef)context
{
    self = [super init];
    if (self != nil)
        objc_setAssociatedObject(self, &NSGraphicsContextCGContextKey,
                                 context == NULL ? nil : [NSValue valueWithPointer:context],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return self;
}

- (CGContextRef)CGContext
{
    return [objc_getAssociatedObject(self, &NSGraphicsContextCGContextKey) pointerValue];
}

+ (NSGraphicsContext *)currentContext
{
    (void)pthread_once(&NSGraphicsContextCurrentKeyOnce,
                       NSGraphicsContextCreateThreadKey);
    if (!NSGraphicsContextKeyReady)
        return nil;
    return (__bridge NSGraphicsContext *)pthread_getspecific(NSGraphicsContextCurrentKey);
}

+ (void)setCurrentContext:(NSGraphicsContext *)context
{
    (void)pthread_once(&NSGraphicsContextCurrentKeyOnce,
                       NSGraphicsContextCreateThreadKey);
    if (!NSGraphicsContextKeyReady)
        return;

    void *replacement = context == nil ? NULL : (__bridge_retained void *)context;
    void *previous = pthread_getspecific(NSGraphicsContextCurrentKey);
    if (pthread_setspecific(NSGraphicsContextCurrentKey, replacement) != 0) {
        if (replacement != NULL)
            (void)(__bridge_transfer id)replacement;
        return;
    }
    if (previous != NULL)
        (void)(__bridge_transfer id)previous;
}

@end
