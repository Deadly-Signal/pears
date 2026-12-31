// SPDX-License-Identifier: MIT
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/runtime.h>
#import <math.h>

#include <pthread.h>

static pthread_key_t NSGraphicsContextCurrentKey;
static pthread_once_t NSGraphicsContextCurrentKeyOnce = PTHREAD_ONCE_INIT;
static int NSGraphicsContextKeyReady;
static char NSGraphicsContextCGContextKey;
static char NSGraphicsContextRenderingStateKey;
static char NSGraphicsContextSavedStatesKey;
static char NSGraphicsContextContextStackKey;
static char NSGraphicsContextOwnsCGContextKey;

static CGBlendMode NSGraphicsContextBlendMode(unsigned long long operation)
{
    switch (operation) {
    case NSCompositeClear: return kCGBlendModeClear;
    case NSCompositeCopy: return kCGBlendModeCopy;
    case NSCompositeSourceOver: return kCGBlendModeNormal;
    case NSCompositeSourceIn: return kCGBlendModeSourceIn;
    case NSCompositeSourceOut: return kCGBlendModeSourceOut;
    case NSCompositeSourceAtop: return kCGBlendModeSourceAtop;
    case NSCompositeDestinationOver: return kCGBlendModeDestinationOver;
    case NSCompositeDestinationIn: return kCGBlendModeDestinationIn;
    case NSCompositeDestinationOut: return kCGBlendModeDestinationOut;
    case NSCompositeDestinationAtop: return kCGBlendModeDestinationAtop;
    case NSCompositeXOR: return kCGBlendModeXOR;
    case NSCompositePlusDarker: return kCGBlendModePlusDarker;
    case NSCompositePlusLighter: return kCGBlendModePlusLighter;
    default: return kCGBlendModeNormal;
    }
}

typedef struct {
    signed char shouldAntialias;
    unsigned long long imageInterpolation;
    CGPoint patternPhase;
    unsigned long long compositingOperation;
    long long colorRenderingIntent;
    signed char flipped;
} NSGraphicsContextRenderingState;

static NSGraphicsContextRenderingState NSGraphicsContextGetRenderingState(NSGraphicsContext *context)
{
    NSGraphicsContextRenderingState state = {0};
    state.shouldAntialias = 1;
    state.compositingOperation = NSCompositeSourceOver;
    NSValue *boxedState = objc_getAssociatedObject(context, &NSGraphicsContextRenderingStateKey);
    if (boxedState != nil)
        [boxedState getValue:&state];
    return state;
}

// CGContext has no pattern-phase getter; retain the value set through this
// wrapper and use the zero phase as the initial default.
static void NSGraphicsContextSetRenderingState(NSGraphicsContext *context,
                                               NSGraphicsContextRenderingState state)
{
    NSValue *boxedState = [NSValue valueWithBytes:&state objCType:@encode(NSGraphicsContextRenderingState)];
    objc_setAssociatedObject(context, &NSGraphicsContextRenderingStateKey, boxedState,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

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
    if (self != nil) {
        objc_setAssociatedObject(self, &NSGraphicsContextCGContextKey,
                                 context == NULL ? nil : [NSValue valueWithPointer:context],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (context != NULL) {
            NSGraphicsContextRenderingState state = {0};
            state.shouldAntialias = 1;
            state.compositingOperation = NSCompositeSourceOver;
            state.imageInterpolation = (unsigned long long)CGContextGetInterpolationQuality(context);
            NSGraphicsContextSetRenderingState(self, state);
        }
    }
    return self;
}

- (void)dealloc
{
    if ([objc_getAssociatedObject(self, &NSGraphicsContextOwnsCGContextKey) boolValue]) {
        CGContextRef context = self.CGContext;
        if (context != NULL)
            CGContextRelease(context);
    }
}

+ (NSGraphicsContext *)graphicsContextWithBitmapWidth:(NSUInteger)width
                                                height:(NSUInteger)height
                                      bitsPerComponent:(NSUInteger)bitsPerComponent
                                           bytesPerRow:(NSUInteger)bytesPerRow
                                             colorSpace:(CGColorSpaceRef)colorSpace
                                            bitmapInfo:(CGBitmapInfo)bitmapInfo
{
    if (width == 0 || height == 0 || bitsPerComponent == 0 || colorSpace == NULL)
        return nil;
    CGContextRef context = CGBitmapContextCreate(NULL, width, height,
                                                  bitsPerComponent, bytesPerRow,
                                                  colorSpace, bitmapInfo);
    if (context == NULL)
        return nil;
    NSGraphicsContext *graphicsContext = [[self alloc] initWithCGContext:context];
    if (graphicsContext == nil) {
        CGContextRelease(context);
        return nil;
    }
    objc_setAssociatedObject(graphicsContext, &NSGraphicsContextOwnsCGContextKey,
                             @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return graphicsContext;
}

+ (NSGraphicsContext *)graphicsContextWithCGContext:(CGContextRef)context
                                              flipped:(signed char)flipped
{
    if (context == NULL)
        return nil;
    NSGraphicsContext *graphicsContext = [[self alloc] initWithCGContext:context];
    graphicsContext.flipped = flipped;
    return graphicsContext;
}

- (CGContextRef)CGContext
{
    return [objc_getAssociatedObject(self, &NSGraphicsContextCGContextKey) pointerValue];
}

- (NSDictionary *)attributes
{
    NSMutableDictionary *attributes = [NSMutableDictionary dictionary];
    CGContextRef context = self.CGContext;
    if (context != NULL)
        [attributes setObject:[NSValue valueWithPointer:(void *)context] forKey:@"CGContext"];
    [attributes setObject:@(self.isFlipped) forKey:@"NSGraphicsContextRepresentationFormat"];
    return [attributes copy];
}

- (signed char)shouldAntialias
{
    return NSGraphicsContextGetRenderingState(self).shouldAntialias;
}

- (void)setShouldAntialias:(signed char)antialias
{
    NSGraphicsContextRenderingState state = NSGraphicsContextGetRenderingState(self);
    state.shouldAntialias = antialias;
    NSGraphicsContextSetRenderingState(self, state);
    CGContextRef context = self.CGContext;
    if (context != NULL)
        CGContextSetShouldAntialias(context, antialias != 0);
}

- (unsigned long long)imageInterpolation
{
    return NSGraphicsContextGetRenderingState(self).imageInterpolation;
}

- (void)setImageInterpolation:(unsigned long long)interpolation
{
    NSGraphicsContextRenderingState state = NSGraphicsContextGetRenderingState(self);
    state.imageInterpolation = interpolation;
    NSGraphicsContextSetRenderingState(self, state);
    CGContextRef context = self.CGContext;
    if (context != NULL)
        CGContextSetInterpolationQuality(context, (CGInterpolationQuality)interpolation);
}

- (CGPoint)patternPhase
{
    return NSGraphicsContextGetRenderingState(self).patternPhase;
}

- (void)setPatternPhase:(CGPoint)phase
{
    if (!isfinite(phase.x) || !isfinite(phase.y))
        phase = CGPointZero;
    NSGraphicsContextRenderingState state = NSGraphicsContextGetRenderingState(self);
    state.patternPhase = phase;
    NSGraphicsContextSetRenderingState(self, state);
    CGContextRef context = self.CGContext;
    if (context != NULL)
        CGContextSetPatternPhase(context, CGSizeMake(phase.x, phase.y));
}

- (void)flushGraphics
{
    CGContextRef context = self.CGContext;
    if (context != NULL)
        CGContextFlush(context);
}

- (unsigned long long)compositingOperation
{
    return NSGraphicsContextGetRenderingState(self).compositingOperation;
}

- (void)setCompositingOperation:(unsigned long long)operation
{
    NSGraphicsContextRenderingState state = NSGraphicsContextGetRenderingState(self);
    state.compositingOperation = operation;
    NSGraphicsContextSetRenderingState(self, state);
    CGContextRef context = self.CGContext;
    if (context != NULL)
        CGContextSetBlendMode(context, NSGraphicsContextBlendMode(operation));
}

- (long long)colorRenderingIntent
{
    return NSGraphicsContextGetRenderingState(self).colorRenderingIntent;
}

- (signed char)isFlipped
{
    return NSGraphicsContextGetRenderingState(self).flipped;
}

- (void)setFlipped:(signed char)flipped
{
    NSGraphicsContextRenderingState state = NSGraphicsContextGetRenderingState(self);
    state.flipped = flipped != 0;
    NSGraphicsContextSetRenderingState(self, state);
}

- (void)setColorRenderingIntent:(long long)intent
{
    NSGraphicsContextRenderingState state = NSGraphicsContextGetRenderingState(self);
    state.colorRenderingIntent = intent;
    NSGraphicsContextSetRenderingState(self, state);
    CGContextRef context = self.CGContext;
    if (context != NULL)
        CGContextSetRenderingIntent(context, (CGColorRenderingIntent)intent);
}

- (void)saveGraphicsState
{
    NSMutableArray *savedStates = objc_getAssociatedObject(self, &NSGraphicsContextSavedStatesKey);
    if (savedStates == nil) {
        savedStates = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(self, &NSGraphicsContextSavedStatesKey, savedStates,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSGraphicsContextRenderingState state = NSGraphicsContextGetRenderingState(self);
    [savedStates addObject:[NSValue valueWithBytes:&state
                                          objCType:@encode(NSGraphicsContextRenderingState)]];
    CGContextRef context = self.CGContext;
    if (context != NULL)
        CGContextSaveGState(context);
}

- (void)restoreGraphicsState
{
    NSMutableArray *savedStates = objc_getAssociatedObject(self, &NSGraphicsContextSavedStatesKey);
    if (savedStates == nil || [savedStates count] == 0)
        return;
    CGContextRef context = self.CGContext;
    if (context != NULL)
        CGContextRestoreGState(context);
    NSValue *boxedState = [savedStates lastObject];
    NSGraphicsContextRenderingState state = {0};
    [boxedState getValue:&state];
    [savedStates removeLastObject];
    NSGraphicsContextSetRenderingState(self, state);
    if (context != NULL) {
        CGContextSetShouldAntialias(context, state.shouldAntialias != 0);
        CGContextSetInterpolationQuality(context, (CGInterpolationQuality)state.imageInterpolation);
        CGContextSetPatternPhase(context, CGSizeMake(state.patternPhase.x, state.patternPhase.y));
        CGContextSetBlendMode(context,
                              NSGraphicsContextBlendMode(state.compositingOperation));
        CGContextSetRenderingIntent(context, (CGColorRenderingIntent)state.colorRenderingIntent);
    }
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

+ (void)_pushGraphicsContext:(NSGraphicsContext *)context
{
    NSMutableArray *stack = objc_getAssociatedObject(NSThread.currentThread,
                                                     &NSGraphicsContextContextStackKey);
    if (stack == nil) {
        stack = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(NSThread.currentThread, &NSGraphicsContextContextStackKey,
                                 stack, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    // NSNull preserves nil entries while allowing a push/pop pair to restore
    // the absence of a current context.
    [stack addObject:context == nil ? (id)[NSNull null] : context];
    [self setCurrentContext:context];
}

+ (NSGraphicsContext *)_popGraphicsContext
{
    NSMutableArray *stack = objc_getAssociatedObject(NSThread.currentThread,
                                                     &NSGraphicsContextContextStackKey);
    if (stack == nil || [stack count] == 0)
        return nil;

    id previous = [stack lastObject];
    [stack removeLastObject];
    NSGraphicsContext *context = previous == [NSNull null] ? nil : previous;
    [self setCurrentContext:context];
    return context;
}

+ (void)saveGraphicsState
{
    [[self currentContext] saveGraphicsState];
}

+ (void)restoreGraphicsState
{
    [[self currentContext] restoreGraphicsState];
}

@end
