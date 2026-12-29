// SPDX-License-Identifier: MIT
#import <AppKit/NSGraphicsContext.h>

#include <pthread.h>

static pthread_key_t NSGraphicsContextCurrentKey;
static pthread_once_t NSGraphicsContextCurrentKeyOnce = PTHREAD_ONCE_INIT;
static int NSGraphicsContextKeyReady;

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

@implementation NSGraphicsContext {
    CGContextRef _CGContext; // borrowed; deliberately not retained/released
}

- (instancetype)initWithCGContext:(CGContextRef)context
{
    self = [super init];
    if (self != nil)
        _CGContext = context;
    return self;
}

- (CGContextRef)CGContext
{
    return _CGContext;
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
