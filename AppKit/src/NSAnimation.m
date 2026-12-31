// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSString.h>
#import <Foundation/NSThread.h>
#import <Foundation/NSTimer.h>
#import <dispatch/dispatch.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

@interface CADisplayLink : NSObject
+ (instancetype)displayLinkWithTarget:(id)target selector:(SEL)selector;
- (void)addToRunLoop:(NSRunLoop *)runLoop forMode:(NSString *)mode;
- (void)invalidate;
@property (nonatomic) NSInteger preferredFramesPerSecond;
@end

static char NSAnimationTimerKey;
static char NSAnimationDisplayLinkKey;
static char NSAnimationTargetTriggersKey;
static char NSAnimationScheduledBlockingKey;
static char NSAnimationProgressHandlerKey;
static char NSAnimationThreadedKey;
static char NSAnimationContextStackKey;
static char NSAnimationContextPendingKey;
static char NSAnimationContextClosedKey;
static char NSAnimationContextCompletedKey;
static char NSAnimationContextTimingFunctionKey;
static char NSAnimationContextDurationKey;
static char NSAnimationContextImplicitKey;
static char NSAnimationContextAsynchronousKey;
static char NSAnimationContextProviderKey;
static char NSAnimationContextExplicitKey;
static char NSAnimationActiveContextsKey;
static char NSAnimationAppliedTimingFunctionKey;
static NSMapTable *NSAnimationDelegates;
static NSString * const NSAnimationBlockingRunLoopMode =
    @"NSAnimationBlockingRunLoopMode";

static void NSAnimationFinishContextTracking(NSAnimation *animation);

@interface NSAnimationContext ()
+ (NSMutableArray<NSAnimationContext *> *)_contextStack;
- (void)_addPendingAnimation;
- (void)_finishPendingAnimation;
- (void)_closeGroup;
@end

@interface PearsAnimationTargetTrigger : NSObject
@property (nonatomic, weak) NSAnimation *animation;
@property (nonatomic) float progress;
@property (nonatomic) BOOL startsAnimation;
@end

@implementation PearsAnimationTargetTrigger
@end

@implementation NSAnimationContext

- (double)duration
{
    NSNumber *value = objc_getAssociatedObject(self, &NSAnimationContextDurationKey);
    return value == nil ? 0.25 : value.doubleValue;
}

- (void)setDuration:(double)value
{
    if (isfinite(value) && value >= 0.0)
        objc_setAssociatedObject(self, &NSAnimationContextDurationKey, @(value),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (id)timingFunction
{
    return objc_getAssociatedObject(self, &NSAnimationContextTimingFunctionKey);
}

- (void)setTimingFunction:(id)value
{
    objc_setAssociatedObject(self, &NSAnimationContextTimingFunctionKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)allowsImplicitAnimation
{
    return [objc_getAssociatedObject(self, &NSAnimationContextImplicitKey) boolValue];
}

- (void)setAllowsImplicitAnimation:(BOOL)value
{
    objc_setAssociatedObject(self, &NSAnimationContextImplicitKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)allowsAsynchronousAnimation
{
    return [objc_getAssociatedObject(self, &NSAnimationContextAsynchronousKey)
        boolValue];
}

- (void)setAllowsAsynchronousAnimation:(BOOL)value
{
    objc_setAssociatedObject(self, &NSAnimationContextAsynchronousKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (id)animationProvider
{
    return objc_getAssociatedObject(self, &NSAnimationContextProviderKey);
}

- (void)setAnimationProvider:(id)value
{
    objc_setAssociatedObject(self, &NSAnimationContextProviderKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)isActive
{
    return [[NSAnimationContext _contextStack] containsObject:self];
}

- (BOOL)isExplicit
{
    return [objc_getAssociatedObject(self, &NSAnimationContextExplicitKey)
        boolValue];
}

- (BOOL)isImplicit
{
    return !self.isExplicit;
}

- (NSAnimationCompletionHandler)completionHandler
{
    return objc_getAssociatedObject(self, &NSAnimationContextCompletedKey);
}

- (void)setCompletionHandler:(NSAnimationCompletionHandler)value
{
    objc_setAssociatedObject(self, &NSAnimationContextCompletedKey, value,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (void)_addPendingAnimation
{
    @synchronized (self) {
        NSUInteger count = [objc_getAssociatedObject(self, &NSAnimationContextPendingKey)
            unsignedIntegerValue];
        objc_setAssociatedObject(self, &NSAnimationContextPendingKey, @(count + 1),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}

- (void)_finishPendingAnimation
{
    NSAnimationCompletionHandler completion = nil;
    @synchronized (self) {
        NSUInteger count = [objc_getAssociatedObject(self, &NSAnimationContextPendingKey)
            unsignedIntegerValue];
        if (count == 0)
            return;
        count--;
        objc_setAssociatedObject(self, &NSAnimationContextPendingKey, @(count),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (count == 0 && [objc_getAssociatedObject(self, &NSAnimationContextClosedKey) boolValue]) {
            completion = self.completionHandler;
            self.completionHandler = nil;
        }
    }
    if (completion != nil)
        dispatch_async(dispatch_get_main_queue(), completion);
}

- (void)_closeGroup
{
    NSAnimationCompletionHandler completion = nil;
    @synchronized (self) {
        objc_setAssociatedObject(self, &NSAnimationContextClosedKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if ([objc_getAssociatedObject(self, &NSAnimationContextPendingKey)
             unsignedIntegerValue] == 0) {
            completion = self.completionHandler;
            self.completionHandler = nil;
        }
    }
    if (completion != nil)
        dispatch_async(dispatch_get_main_queue(), completion);
}

+ (NSMutableArray<NSAnimationContext *> *)_contextStack
{
    NSMutableArray *stack = objc_getAssociatedObject(
        [NSThread currentThread], &NSAnimationContextStackKey);
    if (stack == nil) {
        stack = [NSMutableArray array];
        objc_setAssociatedObject([NSThread currentThread],
            &NSAnimationContextStackKey, stack, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return stack;
}

+ (NSAnimationContext *)currentContext
{
    NSAnimationContext *context = [self _contextStack].lastObject;
    if (context == nil) {
        context = [[self alloc] init];
        context.duration = 0.25;
        context.allowsImplicitAnimation = NO;
    }
    return context;
}

+ (BOOL)_hasActiveGrouping
{
    return [self _contextStack].count != 0;
}

+ (void)addCommitHandler:(NSAnimationCompletionHandler)handler
{
    if (handler == nil)
        return;
    NSAnimationContext *context = [self currentContext];
    NSAnimationCompletionHandler previous = context.completionHandler;
    context.completionHandler = ^{
        if (previous != nil)
            previous();
        handler();
    };
}

+ (void)beginGrouping
{
    NSAnimationContext *context = [[self alloc] init];
    NSAnimationContext *parent = [self currentContext];
    context.duration = parent.duration;
    context.timingFunction = parent.timingFunction;
    context.allowsImplicitAnimation = parent.allowsImplicitAnimation;
    context.allowsAsynchronousAnimation = parent.allowsAsynchronousAnimation;
    context.animationProvider = parent.animationProvider;
    objc_setAssociatedObject(context, &NSAnimationContextExplicitKey, @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [[self _contextStack] addObject:context];
}

+ (void)endGrouping
{
    NSMutableArray *stack = [self _contextStack];
    NSAnimationContext *context = stack.lastObject;
    if (context == nil)
        return;
    [stack removeLastObject];
    [context _closeGroup];
}

+ (void)runAnimationGroup:(NSAnimationGroupBlock)changes
       completionHandler:(NSAnimationCompletionHandler)completionHandler
{
    [self beginGrouping];
    NSAnimationContext *context = [self currentContext];
    context.completionHandler = completionHandler;
    if (changes != nil)
        changes(context);
    [self endGrouping];
}

+ (void)runAnimationGroup:(NSAnimationGroupBlock)changes
{
    [self runAnimationGroup:changes completionHandler:nil];
}

+ (void)flush
{
    /* Groups are committed synchronously by this implementation. */
}

@end

static NSMapTable *NSAnimationDelegateMap(void)
{
    @synchronized ([NSAnimation class]) {
        if (NSAnimationDelegates == nil)
            NSAnimationDelegates = [NSMapTable weakToWeakObjectsMapTable];
        return NSAnimationDelegates;
    }
}

static NSTimer *NSAnimationTimer(NSAnimation *animation)
{
    return objc_getAssociatedObject(animation, &NSAnimationTimerKey);
}

static void NSAnimationSetTimer(NSAnimation *animation, NSTimer *timer)
{
    objc_setAssociatedObject(animation, &NSAnimationTimerKey, timer,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static CADisplayLink *NSAnimationDisplayLink(NSAnimation *animation)
{
    return objc_getAssociatedObject(animation, &NSAnimationDisplayLinkKey);
}

static void NSAnimationSetDisplayLink(NSAnimation *animation,
                                      CADisplayLink *link)
{
    objc_setAssociatedObject(animation, &NSAnimationDisplayLinkKey, link,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static void NSAnimationSetScheduledBlockingMode(NSAnimation *animation,
                                                 BOOL blocking)
{
    objc_setAssociatedObject(animation, &NSAnimationScheduledBlockingKey,
                             @(blocking), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL NSAnimationUsesBlockingRunLoopMode(NSAnimation *animation)
{
    return [objc_getAssociatedObject(animation,
        &NSAnimationScheduledBlockingKey) boolValue];
}

static BOOL NSAnimationIsThreaded(NSAnimation *animation)
{
    return [objc_getAssociatedObject(animation, &NSAnimationThreadedKey)
        boolValue];
}

static void NSAnimationDeliverCallback(NSAnimation *animation, dispatch_block_t callback)
{
    if (NSAnimationIsThreaded(animation)) {
        dispatch_async(dispatch_get_main_queue(), callback);
        return;
    }
    callback();
}

typedef void (^NSAnimationProgressHandler)(float progress, BOOL didStop,
                                            BOOL didFinish);

static NSAnimationProgressHandler NSAnimationProgressHandlerFor(
    NSAnimation *animation)
{
    return objc_getAssociatedObject(animation, &NSAnimationProgressHandlerKey);
}

static void NSAnimationCallProgressHandler(NSAnimation *animation,
                                           float progress, BOOL didStop,
                                           BOOL didFinish)
{
    NSAnimationProgressHandler handler = NSAnimationProgressHandlerFor(animation);
    if (handler != nil)
        handler(progress, didStop, didFinish);
}

static NSMutableArray<PearsAnimationTargetTrigger *> *
NSAnimationTargetTriggers(NSAnimation *animation, BOOL create)
{
    NSMutableArray *triggers = objc_getAssociatedObject(
        animation, &NSAnimationTargetTriggersKey);
    if (triggers == nil && create) {
        triggers = [NSMutableArray array];
        objc_setAssociatedObject(animation, &NSAnimationTargetTriggersKey,
                                 triggers, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return triggers;
}

static void NSAnimationTrackCurrentContext(NSAnimation *animation)
{
    NSAnimationContext *current = [NSAnimationContext currentContext];
    if (!current.allowsImplicitAnimation)
        return;
    NSMutableArray *contexts = [NSMutableArray array];
    for (NSAnimationContext *context in [NSAnimationContext _contextStack]) {
        if (context.allowsImplicitAnimation) {
            [context _addPendingAnimation];
            [contexts addObject:context];
        }
    }
    if (contexts.count != 0) {
        objc_setAssociatedObject(animation, &NSAnimationActiveContextsKey, contexts,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(animation, &NSAnimationAppliedTimingFunctionKey,
                                 current.timingFunction,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (current.duration > 0.0)
            animation.duration = current.duration;
    }
}

static void NSAnimationFinishContextTracking(NSAnimation *animation)
{
    NSArray *contexts = nil;
    @synchronized (animation) {
        contexts = objc_getAssociatedObject(animation, &NSAnimationActiveContextsKey);
        if (contexts == nil)
            return;
        objc_setAssociatedObject(animation, &NSAnimationActiveContextsKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    for (NSAnimationContext *context in contexts)
        [context _finishPendingAnimation];
}

static NSTimeInterval NSAnimationTimerInterval(NSAnimation *animation)
{
    double frameRate = animation.frameRate;
    return frameRate > 0.0 && isfinite(frameRate) ? 1.0 / frameRate : 1.0 / 60.0;
}

static float NSAnimationApplyTimingFunction(id timingFunction, float progress)
{
    if (![timingFunction respondsToSelector:@selector(getControlPointAtIndex:values:)])
        return progress;
    float p1[2] = { 0.25f, 0.1f };
    float p2[2] = { 0.25f, 1.0f };
    SEL pointSelector = @selector(getControlPointAtIndex:values:);
    ((void (*)(id, SEL, NSUInteger, float *))objc_msgSend)(
        timingFunction, pointSelector, 1, p1);
    ((void (*)(id, SEL, NSUInteger, float *))objc_msgSend)(
        timingFunction, pointSelector, 2, p2);
    double low = 0.0, high = 1.0, t = progress;
    for (NSUInteger i = 0; i < 20; i++) {
        double oneMinus = 1.0 - t;
        double x = 3.0 * oneMinus * oneMinus * t * p1[0] +
            3.0 * oneMinus * t * t * p2[0] + t * t * t;
        if (fabs(x - progress) < 1e-5)
            break;
        if (x < progress) low = t; else high = t;
        t = (low + high) * 0.5;
    }
    double oneMinus = 1.0 - t;
    return (float)(3.0 * oneMinus * oneMinus * t * p1[1] +
        3.0 * oneMinus * t * t * p2[1] + t * t * t);
}

@interface NSAnimation ()
- (void)_animationTimerFired:(NSTimer *)timer;
- (void)_animationDisplayLinkFired:(CADisplayLink *)link;
- (void)_runInNewThread;
- (void)_scheduleTimerOnRunLoop:(NSRunLoop *)runLoop;
- (void)_addTargetAnimation:(NSAnimation *)animation
                      start:(BOOL)start
                 atProgress:(float)progress;
- (void)_setProgressHandler:(NSAnimationProgressHandler)handler;
- (NSAnimationProgressHandler)_progressHandler;
- (void)_setSendProgressAllTheTime:(signed char)send;
@end

@implementation NSAnimation

- (instancetype)init
{
    return [self initWithDuration:1.0 animationCurve:NSAnimationEaseInOut];
}

- (instancetype)initWithDuration:(double)duration animationCurve:(NSAnimationCurve)curve
{
    if ((self = [super init])) {
        _duration = isfinite(duration) && duration > 0.0 ? duration : 1.0;
        _framesPerSecond = 60.0f;
        _currentProgress = 0.0f;
        _progressMarks = @[];
        self.animationCurve = curve;
    }
    return self;
}

- (void)dealloc
{
    [NSAnimationTimer(self) invalidate];
    [NSAnimationDisplayLink(self) invalidate];
}

- (double)duration { return _duration; }
- (void)setDuration:(double)value
{
    if (isfinite(value) && value > 0.0)
        _duration = value;
}

- (NSAnimationBlockingMode)animationBlockingMode
{
    return (NSAnimationBlockingMode)((_aFlags.animationBlockingMode) & 0x3U);
}

- (void)setAnimationBlockingMode:(NSAnimationBlockingMode)value
{
    _aFlags.animationBlockingMode = ((unsigned int)value) & 0x3U;
}

- (float)frameRate { return _framesPerSecond; }
- (void)setFrameRate:(float)value
{
    if (!isfinite(value) || value <= 0.0f)
        return;
    /* Display links and timers both become unreliable at extreme rates. */
    value = fminf(value, 240.0f);
    @synchronized (self) {
        _framesPerSecond = value;
        if (_aFlags.animating && !NSAnimationIsThreaded(self)) {
            NSRunLoop *runLoop = _scheduledRunLoop ?: [NSRunLoop currentRunLoop];
            [self _scheduleTimerOnRunLoop:runLoop];
        } else if (_aFlags.animating) {
            CADisplayLink *link = NSAnimationDisplayLink(self);
            if (link != nil)
                link.preferredFramesPerSecond = (NSInteger)lrintf(value);
        }
    }
}

- (NSAnimationCurve)animationCurve { return (NSAnimationCurve)_aFlags.animationCurve; }
- (void)setAnimationCurve:(NSAnimationCurve)value
{
    /* Tahoe stores curve values 0...4 in the 8-bit animationCurve field. */
    if ((NSUInteger)value <= 4U)
        _aFlags.animationCurve = (unsigned int)value;
}

- (float)currentProgress
{
    @synchronized (self) {
        return _currentProgress;
    }
}
- (void)setCurrentProgress:(float)value
{
    if (!isfinite(value))
        return;

    BOOL finished = NO;
    float progress = fminf(1.0f, fmaxf(0.0f, value));
    NSMutableArray<NSNumber *> *reachedMarks = [NSMutableArray array];
    NSMutableArray<PearsAnimationTargetTrigger *> *reachedTriggers =
        [NSMutableArray array];
    @synchronized (self) {
        float previous = _currentProgress;
        _currentProgress = progress;
        NSArray<NSNumber *> *marks = self.progressMarks;
        while (_nextProgressMark >= 0 &&
               (NSUInteger)_nextProgressMark < marks.count) {
            NSNumber *number = marks[(NSUInteger)_nextProgressMark];
            float mark = number.floatValue;
            if (mark > progress)
                break;
            if (mark > previous || (previous == 0.0f && mark == 0.0f))
                [reachedMarks addObject:number];
            _nextProgressMark++;
        }
        NSMutableArray<PearsAnimationTargetTrigger *> *triggers =
            NSAnimationTargetTriggers(self, NO);
        for (PearsAnimationTargetTrigger *trigger in [triggers copy]) {
            if (trigger.progress <= progress &&
                (trigger.progress > previous ||
                 (previous == 0.0f && trigger.progress == 0.0f))) {
                [reachedTriggers addObject:trigger];
                [triggers removeObjectIdenticalTo:trigger];
            }
        }
        if (progress >= 1.0f && _aFlags.animating) {
            _aFlags.animating = 0;
            [NSAnimationTimer(self) invalidate];
            NSAnimationSetTimer(self, nil);
            [NSAnimationDisplayLink(self) invalidate];
            NSAnimationSetDisplayLink(self, nil);
            _scheduledRunLoop = nil;
            finished = YES;
        }
    }
    id<NSAnimationDelegate> delegate = self.delegate;
    BOOL sendProgress = _aFlags.sendProgressAllTheTime;
    NSAnimationDeliverCallback(self, ^{
        if ([delegate respondsToSelector:@selector(animation:didReachProgressMark:)]) {
            for (NSNumber *mark in reachedMarks)
                [delegate animation:self didReachProgressMark:mark.floatValue];
        }
        if (sendProgress)
            NSAnimationCallProgressHandler(self, progress, NO, finished);
        for (PearsAnimationTargetTrigger *trigger in reachedTriggers) {
            NSAnimation *target = trigger.animation;
            if (target == nil)
                continue;
            if (trigger.startsAnimation)
                [target startAnimation];
            else
                [target stopAnimation];
        }
        if (finished && [delegate respondsToSelector:@selector(animationDidEnd:)])
            [delegate animationDidEnd:self];
        if (finished)
            NSAnimationFinishContextTracking(self);
    });
}

- (float)currentValue
{
    float progress = self.currentProgress;
    id timingFunction = objc_getAssociatedObject(self,
        &NSAnimationAppliedTimingFunctionKey);
    if (timingFunction != nil)
        progress = NSAnimationApplyTimingFunction(timingFunction, progress);
    id<NSAnimationDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(animation:valueForProgress:)]) {
        float value = [delegate animation:self valueForProgress:progress];
        if (isfinite(value))
            return value;
    }

    switch (self.animationCurve) {
        case NSAnimationEaseInOut:
            return (float)pow(sin(M_PI_2 * (double)progress), 2.0);
        case NSAnimationEaseIn:
            return (float)pow(sin(M_PI_2 * (double)progress), 3.0);
        case NSAnimationEaseOut:
            /* Tahoe's legacy ease-out curve is intentionally linear. */
            return progress;
        case NSAnimationLinear:
            return progress;
        case NSAnimationEaseInOutExponential: {
            double p = (double)progress;
            double value;
            if (p < 0.5) {
                value = 0.5 * exp(-0.6 * (1.0 - 2.0 * p)) *
                    sin(M_PI * p);
            } else {
                value = 1.0 - 0.5 * exp(-0.6 * (2.0 * p - 1.0)) *
                    sin(M_PI * (1.0 - p));
            }
            return (float)fmin(1.0, fmax(0.0, value));
        }
    }
    return progress;
}

- (signed char)isAnimating
{
    @synchronized (self) {
        return _aFlags.animating ? 1 : 0;
    }
}

- (id<NSAnimationDelegate>)delegate
{
    @synchronized ([NSAnimation class]) {
        return [NSAnimationDelegateMap() objectForKey:self];
    }
}

- (void)setDelegate:(id<NSAnimationDelegate>)delegate
{
    @synchronized (self) {
        @synchronized ([NSAnimation class]) {
            NSMapTable *delegates = NSAnimationDelegateMap();
            if (delegate == nil)
                [delegates removeObjectForKey:self];
            else
                [delegates setObject:delegate forKey:self];
        }
        _aFlags.delegateAnimationShouldStart =
            [delegate respondsToSelector:@selector(animationShouldStart:)];
        _aFlags.delegateAnimationDidStop =
            [delegate respondsToSelector:@selector(animationDidStop:)];
        _aFlags.delegateAnimationDidEnd =
            [delegate respondsToSelector:@selector(animationDidEnd:)];
        _aFlags.delegateAnimationValueForProgress =
            [delegate respondsToSelector:@selector(animation:valueForProgress:)];
        _aFlags.delegateAnimationDidReachProgressMark =
            [delegate respondsToSelector:@selector(animation:didReachProgressMark:)];
    }
}

- (NSArray *)progressMarks
{
    return _progressMarks ?: @[];
}

- (void)setProgressMarks:(NSArray *)marks
{
    NSMutableArray<NSNumber *> *normalized = [NSMutableArray array];
    for (id item in marks) {
        if (![item respondsToSelector:@selector(floatValue)])
            continue;
        float value = [item floatValue];
        if (!isfinite(value) || value < 0.0f || value > 1.0f)
            continue;
        NSNumber *number = @(value);
        if (![normalized containsObject:number])
            [normalized addObject:number];
    }
    [normalized sortUsingComparator:^NSComparisonResult(NSNumber *left, NSNumber *right) {
        if (left.floatValue < right.floatValue) return NSOrderedAscending;
        if (left.floatValue > right.floatValue) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    _progressMarks = [normalized copy];
    _nextProgressMark = 0;
}

- (NSArray *)runLoopModesForAnimating
{
    return @[NSRunLoopCommonModes];
}

- (void)addProgressMark:(float)progress
{
    if (!isfinite(progress) || progress < 0.0f || progress > 1.0f)
        return;
    NSMutableArray *marks = [self.progressMarks mutableCopy];
    NSNumber *mark = @(progress);
    if (![marks containsObject:mark])
        [marks addObject:mark];
    self.progressMarks = marks;
}

- (void)removeProgressMark:(float)progress
{
    if (!isfinite(progress))
        return;
    NSMutableArray *marks = [self.progressMarks mutableCopy];
    NSUInteger index = [marks indexOfObject:@(progress)];
    if (index != NSNotFound)
        [marks removeObjectAtIndex:index];
    self.progressMarks = marks;
}

- (void)_scheduleTimerOnRunLoop:(NSRunLoop *)runLoop
{
    if (runLoop == nil || !_aFlags.animating)
        return;
    [NSAnimationTimer(self) invalidate];
    [NSAnimationDisplayLink(self) invalidate];
    NSAnimationSetDisplayLink(self, nil);
    Class displayLinkClass = NSClassFromString(@"CADisplayLink");
    CADisplayLink *link = displayLinkClass == Nil ? nil :
        [displayLinkClass displayLinkWithTarget:self
                                       selector:@selector(_animationDisplayLinkFired:)];
    if (link != nil) {
        NSInteger rate = (NSInteger)lrintf(self.frameRate);
        link.preferredFramesPerSecond = rate > 0 ? rate : 60;
        NSArray *modes = NSAnimationUsesBlockingRunLoopMode(self) ?
            @[NSAnimationBlockingRunLoopMode] : self.runLoopModesForAnimating;
        NSAnimationSetDisplayLink(self, link);
        _scheduledRunLoop = runLoop;
        for (id mode in modes)
            [link addToRunLoop:runLoop forMode:mode];
        return;
    }
    __weak NSAnimation *weakAnimation = self;
    NSTimer *timer = [NSTimer timerWithTimeInterval:NSAnimationTimerInterval(self)
                                            repeats:YES
                                              block:^(NSTimer *firedTimer) {
        [weakAnimation _animationTimerFired:firedTimer];
    }];
    NSAnimationSetTimer(self, timer);
    _scheduledRunLoop = runLoop;
    if (NSAnimationUsesBlockingRunLoopMode(self)) {
        [runLoop addTimer:timer forMode:NSAnimationBlockingRunLoopMode];
        return;
    }
    NSArray *modes = self.runLoopModesForAnimating;
    if (modes.count == 0)
        modes = @[NSRunLoopCommonModes];
    for (id mode in modes) {
        if ([mode isKindOfClass:[NSString class]] && [mode length] > 0)
            [runLoop addTimer:timer forMode:mode];
    }
}

- (void)_animationDisplayLinkFired:(CADisplayLink *)link
{
    if (link != NSAnimationDisplayLink(self))
        return;
    [self _advanceTimeWithDisplayLink:link];
}

- (void)_advanceTimeWithDisplayLink:(CADisplayLink *)link
{
    (void)link;
    [self _animationTimerFired:NSAnimationTimer(self)];
}

- (void)startAnimation
{
    NSAnimationBlockingMode blockingMode = self.animationBlockingMode;
    id<NSAnimationDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(animationShouldStart:)] &&
        ![delegate animationShouldStart:self])
        return;

    if (blockingMode == NSAnimationNonblockingThreaded) {
        [self _runInNewThread];
        return;
    }

    NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
    BOOL blocksUserInput = blockingMode == NSAnimationBlocking;
    @synchronized (self) {
        if (_aFlags.animating)
            return;
        _currentProgress = 0.0f;
        _startTime = CFAbsoluteTimeGetCurrent();
        _nextProgressMark = 0;
        _aFlags.animating = 1;
        NSAnimationTrackCurrentContext(self);
        NSAnimationSetScheduledBlockingMode(self, blocksUserInput);
        objc_setAssociatedObject(self, &NSAnimationThreadedKey, @NO,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self _scheduleTimerOnRunLoop:runLoop];
    }

    if (blocksUserInput) {
        while (self.isAnimating) {
            NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:
                NSAnimationTimerInterval(self)];
            (void)[runLoop runMode:NSAnimationBlockingRunLoopMode
                         beforeDate:deadline];
        }
    }
}

- (void)_runInNewThread
{
    @synchronized (self) {
        if (_aFlags.animating)
            return;
        _currentProgress = 0.0f;
        _startTime = CFAbsoluteTimeGetCurrent();
        _nextProgressMark = 0;
        _aFlags.animating = 1;
        NSAnimationTrackCurrentContext(self);
        NSAnimationSetScheduledBlockingMode(self, NO);
        objc_setAssociatedObject(self, &NSAnimationThreadedKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    /* Tahoe runs threaded animations on a utility queue, independently of the
       caller's run loop. Keep the timer and callbacks on that worker loop. */
    __weak NSAnimation *weakAnimation = self;
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        NSAnimation *animation = weakAnimation;
        if (animation == nil || !animation.isAnimating)
            return;
        NSRunLoop *runLoop = [NSRunLoop currentRunLoop];
        @synchronized (animation) {
            if (!animation->_aFlags.animating)
                return;
            [animation _scheduleTimerOnRunLoop:runLoop];
        }
        while (animation.isAnimating) {
            NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:
                NSAnimationTimerInterval(animation)];
            (void)[runLoop runMode:NSRunLoopCommonModes beforeDate:deadline];
        }
    });
}

- (void)stopAnimation
{
    BOOL stopped = NO;
    float progress = 0.0f;
    @synchronized (self) {
        if (_aFlags.animating) {
            progress = _currentProgress;
            _aFlags.animating = 0;
            [NSAnimationTimer(self) invalidate];
            NSAnimationSetTimer(self, nil);
            [NSAnimationDisplayLink(self) invalidate];
            NSAnimationSetDisplayLink(self, nil);
            _scheduledRunLoop = nil;
            stopped = YES;
        }
    }
    id<NSAnimationDelegate> delegate = self.delegate;
    if (stopped) {
        NSAnimationDeliverCallback(self, ^{
            if ([delegate respondsToSelector:@selector(animationDidStop:)])
                [delegate animationDidStop:self];
            NSAnimationCallProgressHandler(self, progress, YES, NO);
            NSAnimationFinishContextTracking(self);
        });
    }
}

- (NSAnimationProgressHandler)_progressHandler
{
    return NSAnimationProgressHandlerFor(self);
}

- (void)_setProgressHandler:(NSAnimationProgressHandler)handler
{
    objc_setAssociatedObject(self, &NSAnimationProgressHandlerKey, handler,
                             OBJC_ASSOCIATION_COPY_NONATOMIC);
}

- (void)_setSendProgressAllTheTime:(signed char)send
{
    _aFlags.sendProgressAllTheTime = send != 0;
}

- (void)_addTargetAnimation:(NSAnimation *)animation
                      start:(BOOL)start
                 atProgress:(float)progress
{
    if (animation == nil || !isfinite(progress) || progress < 0.0f ||
        progress > 1.0f)
        return;

    PearsAnimationTargetTrigger *trigger =
        [[PearsAnimationTargetTrigger alloc] init];
    trigger.animation = animation;
    trigger.progress = progress;
    trigger.startsAnimation = start;

    BOOL alreadyReached = NO;
    @synchronized (self) {
        alreadyReached = self.currentProgress >= progress &&
            (self.isAnimating || self.currentProgress >= 1.0f || progress > 0.0f);
        if (!alreadyReached)
            [NSAnimationTargetTriggers(self, YES) addObject:trigger];
    }
    if (alreadyReached) {
        if (start)
            [animation startAnimation];
        else
            [animation stopAnimation];
    }
}

- (void)startWhenAnimation:(NSAnimation *)animation reachesProgress:(float)progress
{
    [animation _addTargetAnimation:self start:YES atProgress:progress];
}

- (void)stopWhenAnimation:(NSAnimation *)animation reachesProgress:(float)progress
{
    [animation _addTargetAnimation:self start:NO atProgress:progress];
}

- (void)_animationTimerFired:(NSTimer *)timer
{
    id<NSAnimationDelegate> delegate = self.delegate;
    NSMutableArray<NSNumber *> *reachedMarks = [NSMutableArray array];
    NSMutableArray<PearsAnimationTargetTrigger *> *reachedTriggers =
        [NSMutableArray array];
    BOOL finished = NO;
    @synchronized (self) {
        BOOL displayLinkTick = timer == nil &&
            NSAnimationDisplayLink(self) != nil;
        if (!_aFlags.animating ||
            (!displayLinkTick && timer != NSAnimationTimer(self)))
            return;
        float previous = _currentProgress;
        double duration = _duration > 0.0 ? _duration : 1.0;
        double elapsed = CFAbsoluteTimeGetCurrent() - _startTime;
        _currentProgress = (float)fmin(1.0, fmax(0.0, elapsed / duration));
        NSArray<NSNumber *> *marks = self.progressMarks;
        while (_nextProgressMark >= 0 &&
               (NSUInteger)_nextProgressMark < marks.count) {
            NSNumber *number = marks[(NSUInteger)_nextProgressMark];
            float mark = number.floatValue;
            if (mark > _currentProgress)
                break;
            if (mark > previous || (previous == 0.0f && mark == 0.0f))
                [reachedMarks addObject:number];
            _nextProgressMark++;
        }
        NSMutableArray<PearsAnimationTargetTrigger *> *triggers =
            NSAnimationTargetTriggers(self, NO);
        for (PearsAnimationTargetTrigger *trigger in [triggers copy]) {
            if (trigger.progress <= _currentProgress &&
                (trigger.progress > previous ||
                 (previous == 0.0f && trigger.progress == 0.0f))) {
                [reachedTriggers addObject:trigger];
                [triggers removeObjectIdenticalTo:trigger];
            }
        }
        if (_currentProgress >= 1.0f) {
            _aFlags.animating = 0;
            [timer invalidate];
            NSAnimationSetTimer(self, nil);
            [NSAnimationDisplayLink(self) invalidate];
            NSAnimationSetDisplayLink(self, nil);
            _scheduledRunLoop = nil;
            finished = YES;
        }
    }
    float progress = _currentProgress;
    BOOL sendProgress = _aFlags.sendProgressAllTheTime;
    NSAnimationDeliverCallback(self, ^{
        if ([delegate respondsToSelector:@selector(animation:didReachProgressMark:)]) {
            for (NSNumber *mark in reachedMarks)
                [delegate animation:self didReachProgressMark:mark.floatValue];
        }
        if (sendProgress)
            NSAnimationCallProgressHandler(self, progress, NO, finished);
        for (PearsAnimationTargetTrigger *trigger in reachedTriggers) {
            NSAnimation *target = trigger.animation;
            if (target == nil)
                continue;
            if (trigger.startsAnimation)
                [target startAnimation];
            else
                [target stopAnimation];
        }
        if (finished && [delegate respondsToSelector:@selector(animationDidEnd:)])
            [delegate animationDidEnd:self];
        if (finished)
            NSAnimationFinishContextTracking(self);
    });
}

@end
