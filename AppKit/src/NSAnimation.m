// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSTimer.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#include <math.h>

static char NSAnimationTimerKey;
static NSMapTable *NSAnimationDelegates;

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

static NSTimeInterval NSAnimationTimerInterval(NSAnimation *animation)
{
    double frameRate = animation.frameRate;
    return frameRate > 0.0 && isfinite(frameRate) ? 1.0 / frameRate : 1.0 / 60.0;
}

@interface NSAnimation ()
- (void)_animationTimerFired:(NSTimer *)timer;
- (void)_scheduleTimerOnRunLoop:(NSRunLoop *)runLoop;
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
}

- (double)duration { return _duration; }
- (void)setDuration:(double)value
{
    if (isfinite(value) && value > 0.0)
        _duration = value;
}

- (float)frameRate { return _framesPerSecond; }
- (void)setFrameRate:(float)value
{
    if (!isfinite(value) || value <= 0.0f)
        return;
    _framesPerSecond = value;
    if (_aFlags.animating) {
        NSRunLoop *runLoop = _scheduledRunLoop ?: [NSRunLoop currentRunLoop];
        [self _scheduleTimerOnRunLoop:runLoop];
    }
}

- (NSAnimationCurve)animationCurve { return (NSAnimationCurve)_aFlags.animationCurve; }
- (void)setAnimationCurve:(NSAnimationCurve)value
{
    if (value <= NSAnimationLinear)
        _aFlags.animationCurve = (unsigned int)value;
}

- (float)currentProgress { return _currentProgress; }
- (void)setCurrentProgress:(float)value
{
    if (!isfinite(value))
        return;

    BOOL finished = NO;
    @synchronized (self) {
        _currentProgress = fminf(1.0f, fmaxf(0.0f, value));
        if (_currentProgress >= 1.0f && _aFlags.animating) {
            _aFlags.animating = 0;
            [NSAnimationTimer(self) invalidate];
            NSAnimationSetTimer(self, nil);
            _scheduledRunLoop = nil;
            finished = YES;
        }
    }
    if (finished) {
        id<NSAnimationDelegate> delegate = self.delegate;
        if ([delegate respondsToSelector:@selector(animationDidEnd:)])
            [delegate animationDidEnd:self];
    }
}

- (float)currentValue
{
    float progress = _currentProgress;
    id<NSAnimationDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(animation:valueForProgress:)]) {
        float value = [delegate animation:self valueForProgress:progress];
        if (isfinite(value))
            return value;
    }

    switch (self.animationCurve) {
        case NSAnimationEaseInOut:
            return progress < 0.5f ? 2.0f * progress * progress :
                1.0f - 2.0f * (1.0f - progress) * (1.0f - progress);
        case NSAnimationEaseIn:
            return progress * progress;
        case NSAnimationEaseOut:
            return 1.0f - (1.0f - progress) * (1.0f - progress);
        case NSAnimationLinear:
            return progress;
    }
    return progress;
}

- (signed char)isAnimating { return _aFlags.animating ? 1 : 0; }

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
    __weak NSAnimation *weakAnimation = self;
    NSTimer *timer = [NSTimer timerWithTimeInterval:NSAnimationTimerInterval(self)
                                            repeats:YES
                                              block:^(NSTimer *firedTimer) {
        [weakAnimation _animationTimerFired:firedTimer];
    }];
    NSAnimationSetTimer(self, timer);
    _scheduledRunLoop = runLoop;
    [runLoop addTimer:timer forMode:NSRunLoopCommonModes];
}

- (void)startAnimation
{
    id<NSAnimationDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(animationShouldStart:)] &&
        ![delegate animationShouldStart:self])
        return;

    @synchronized (self) {
        if (_aFlags.animating)
            return;
        _currentProgress = 0.0f;
        _startTime = CFAbsoluteTimeGetCurrent();
        _nextProgressMark = 0;
        _aFlags.animating = 1;
        [self _scheduleTimerOnRunLoop:[NSRunLoop currentRunLoop]];
    }
}

- (void)stopAnimation
{
    BOOL stopped = NO;
    @synchronized (self) {
        if (_aFlags.animating) {
            _aFlags.animating = 0;
            [NSAnimationTimer(self) invalidate];
            NSAnimationSetTimer(self, nil);
            _scheduledRunLoop = nil;
            stopped = YES;
        }
    }
    id<NSAnimationDelegate> delegate = self.delegate;
    if (stopped && [delegate respondsToSelector:@selector(animationDidStop:)])
        [delegate animationDidStop:self];
}

- (void)_animationTimerFired:(NSTimer *)timer
{
    id<NSAnimationDelegate> delegate = self.delegate;
    NSMutableArray<NSNumber *> *reachedMarks = [NSMutableArray array];
    BOOL finished = NO;
    @synchronized (self) {
        if (!_aFlags.animating || timer != NSAnimationTimer(self))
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
        if (_currentProgress >= 1.0f) {
            _aFlags.animating = 0;
            [timer invalidate];
            NSAnimationSetTimer(self, nil);
            _scheduledRunLoop = nil;
            finished = YES;
        }
    }

    if ([delegate respondsToSelector:@selector(animation:didReachProgressMark:)]) {
        for (NSNumber *mark in reachedMarks)
            [delegate animation:self didReachProgressMark:mark.floatValue];
    }
    if (finished && [delegate respondsToSelector:@selector(animationDidEnd:)])
        [delegate animationDidEnd:self];
}

@end
