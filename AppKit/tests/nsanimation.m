// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSDate.h>
#include <assert.h>

@interface NSThread : NSObject
+ (BOOL)isMainThread;
@end

typedef void (^AnimationProgressHandler)(float progress, BOOL didStop,
                                         BOOL didFinish);

@interface NSAnimation (AnimationProgressHandlerTesting)
- (void)_setProgressHandler:(AnimationProgressHandler)handler;
- (void)_setSendProgressAllTheTime:(signed char)send;
@end

@interface AnimationProbe : NSObject <NSAnimationDelegate>
@property (nonatomic) BOOL allowStart;
@property (nonatomic) NSUInteger starts;
@property (nonatomic) NSUInteger stops;
@property (nonatomic) NSUInteger ends;
@property (nonatomic) NSUInteger marks;
@property (nonatomic) BOOL endOnMainThread;
@end

@implementation AnimationProbe
- (signed char)animationShouldStart:(NSAnimation *)animation
{
    (void)animation;
    self.starts++;
    return self.allowStart;
}
- (void)animationDidStop:(NSAnimation *)animation
{
    (void)animation;
    self.stops++;
}
- (void)animationDidEnd:(NSAnimation *)animation
{
    (void)animation;
    self.endOnMainThread = [NSThread isMainThread];
    self.ends++;
}
- (void)animation:(NSAnimation *)animation didReachProgressMark:(float)mark
{
    (void)animation;
    assert(mark > 0.0f && mark < 1.0f);
    self.marks++;
}
@end

int main(void)
{
    NSAnimation *blocking = [[NSAnimation alloc] initWithDuration:0.03
                                                   animationCurve:NSAnimationLinear];
    assert(blocking.animationBlockingMode == NSAnimationBlocking);
    [blocking startAnimation];
    assert(!blocking.isAnimating && blocking.currentProgress == 1.0f);

    NSAnimation *threaded = [[NSAnimation alloc] initWithDuration:0.04
                                                    animationCurve:NSAnimationLinear];
    AnimationProbe *threadedProbe = [[AnimationProbe alloc] init];
    threadedProbe.allowStart = YES;
    threaded.delegate = threadedProbe;
    threaded.animationBlockingMode = NSAnimationNonblockingThreaded;
    [threaded startAnimation];
    assert(threaded.isAnimating);
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.08]];
    assert(!threaded.isAnimating && threaded.currentProgress == 1.0f);
    assert(threadedProbe.ends == 1 && threadedProbe.endOnMainThread);

    threaded.duration = 1.0;
    [threaded startAnimation];
    [threaded stopAnimation];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.01]];
    assert(!threaded.isAnimating && threadedProbe.stops == 1);
    assert(!threadedProbe.endOnMainThread);

    NSAnimation *animation = [[NSAnimation alloc] initWithDuration:2.5
                                                    animationCurve:NSAnimationLinear];
    animation.animationBlockingMode = NSAnimationNonblocking;
    assert(animation.animationBlockingMode == NSAnimationNonblocking);
    assert(animation.duration == 2.5);
    assert(animation.frameRate == 60.0f);
    assert(animation.currentProgress == 0.0f);
    assert(animation.currentValue == 0.0f);
    animation.duration = 0.0;
    assert(animation.duration == 2.5);
    animation.duration = -1.0;
    assert(animation.duration == 2.5);
    animation.duration = 2.5;
    animation.currentProgress = 0.4f;
    assert(animation.currentValue == 0.4f);
    animation.animationCurve = NSAnimationEaseIn;
    assert(animation.currentValue > 0.345f && animation.currentValue < 0.347f);
    animation.animationCurve = NSAnimationEaseOut;
    assert(animation.currentValue == 0.4f);
    animation.animationCurve = NSAnimationEaseInOut;
    assert(animation.currentValue > 0.587f && animation.currentValue < 0.589f);
    animation.animationCurve = NSAnimationEaseInOutExponential;
    assert(animation.currentValue > 0.649f && animation.currentValue < 0.651f);
    animation.animationCurve = NSAnimationLinear;
    animation.currentProgress = 0.0f;
    assert(animation.currentValue == 0.0f);
    animation.currentProgress = 0.5f;
    assert(animation.currentValue == 0.5f);
    animation.currentProgress = 1.0f;
    assert(animation.currentValue == 1.0f);
    animation.animationCurve = NSAnimationEaseInOutExponential;
    assert(animation.animationCurve == NSAnimationEaseInOutExponential);
    assert(animation.currentValue == 1.0f);
    animation.animationCurve = (NSAnimationCurve)5;
    assert(animation.animationCurve == NSAnimationEaseInOutExponential);
    animation.animationCurve = NSAnimationEaseIn;
    animation.currentProgress = 2.0f;
    assert(animation.currentProgress == 1.0f);
    assert(!animation.isAnimating);
    [animation startAnimation];
    assert(animation.isAnimating && animation.currentProgress == 0.0f);
    [animation stopAnimation];
    assert(!animation.isAnimating);

    AnimationProbe *probe = [[AnimationProbe alloc] init];
    probe.allowStart = YES;
    animation.delegate = probe;
    animation.duration = 0.06;
    animation.progressMarks = @[@0.2f, @0.7f, @0.7f, @1.2f];
    assert(animation.progressMarks.count == 2);
    assert(animation.runLoopModesForAnimating.count == 1);
    [animation startAnimation];
    assert(animation.isAnimating && probe.starts == 1);
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.12]];
    assert(!animation.isAnimating && probe.ends == 1 && probe.marks == 2);

    /* Tahoe keeps this progress callback private; exercise it without adding
       public surface or changing NSAnimation's measured ivar layout. */
    __block NSUInteger progressCalls = 0;
    __block BOOL progressDidStop = NO;
    __block BOOL progressDidFinish = NO;
    void (^handler)(float, BOOL, BOOL) = ^(float progress, BOOL didStop,
                                           BOOL didFinish) {
        assert(progress >= 0.0f && progress <= 1.0f);
        progressCalls++;
        progressDidStop = didStop;
        progressDidFinish = didFinish;
    };
    [animation _setProgressHandler:handler];
    [animation _setSendProgressAllTheTime:1];
    [animation startAnimation];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.12]];
    assert(progressCalls > 0 && progressDidFinish && !progressDidStop);

    animation.duration = 1.0;
    [animation startAnimation];
    [animation stopAnimation];
    assert(!animation.isAnimating && probe.stops == 1);
    assert(progressDidStop && !progressDidFinish);

    probe.allowStart = NO;
    [animation startAnimation];
    assert(!animation.isAnimating && probe.starts == 3);

    NSAnimation *source = [[NSAnimation alloc] initWithDuration:0.12
                                                  animationCurve:NSAnimationLinear];
    source.animationBlockingMode = NSAnimationNonblocking;
    NSAnimation *chainedStart = [[NSAnimation alloc] initWithDuration:1.0
                                                       animationCurve:NSAnimationLinear];
    chainedStart.animationBlockingMode = NSAnimationNonblocking;
    [chainedStart startWhenAnimation:source reachesProgress:0.35f];
    assert(!chainedStart.isAnimating);
    [source startAnimation];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.08]];
    assert(chainedStart.isAnimating);
    [chainedStart stopAnimation];

    NSAnimation *chainedStop = [[NSAnimation alloc] initWithDuration:1.0
                                                      animationCurve:NSAnimationLinear];
    chainedStop.animationBlockingMode = NSAnimationNonblocking;
    AnimationProbe *stopProbe = [[AnimationProbe alloc] init];
    stopProbe.allowStart = YES;
    chainedStop.delegate = stopProbe;
    [chainedStop startAnimation];
    [chainedStop stopWhenAnimation:source reachesProgress:0.8f];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.1]];
    assert(!source.isAnimating && !chainedStop.isAnimating);
    assert(stopProbe.stops == 1);

    NSAnimation *manualSource = [[NSAnimation alloc] initWithDuration:1.0
                                                       animationCurve:NSAnimationLinear];
    NSAnimation *manualTarget = [[NSAnimation alloc] initWithDuration:1.0
                                                       animationCurve:NSAnimationLinear];
    manualSource.animationBlockingMode = NSAnimationNonblocking;
    manualTarget.animationBlockingMode = NSAnimationNonblocking;
    AnimationProbe *manualProbe = [[AnimationProbe alloc] init];
    manualProbe.allowStart = YES;
    manualSource.delegate = manualProbe;
    manualSource.progressMarks = @[@0.25f, @0.5f, @0.75f];
    [manualTarget startWhenAnimation:manualSource reachesProgress:0.5f];
    [manualSource startAnimation];
    manualSource.currentProgress = 0.6f;
    assert(manualTarget.isAnimating);
    assert(manualProbe.marks == 2);
    [manualTarget stopAnimation];
    [manualSource stopAnimation];
    return 0;
}
