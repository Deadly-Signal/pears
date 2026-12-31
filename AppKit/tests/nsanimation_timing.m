// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSRunLoop.h>
#include <assert.h>
#include <math.h>

@interface TimingAnimationProbe : NSObject <NSAnimationDelegate>
@property (nonatomic) NSUInteger endCount;
@property (nonatomic) NSUInteger stopCount;
@property (nonatomic) NSUInteger markCount;
@end

@implementation TimingAnimationProbe
- (void)animationDidEnd:(NSAnimation *)animation
{
    (void)animation;
    self.endCount++;
}
- (void)animationDidStop:(NSAnimation *)animation
{
    (void)animation;
    self.stopCount++;
}
- (void)animation:(NSAnimation *)animation didReachProgressMark:(float)mark
{
    (void)animation;
    (void)mark;
    self.markCount++;
}
@end

int main(void)
{
    NSAnimation *animation = [[NSAnimation alloc] initWithDuration:0.04
        animationCurve:NSAnimationLinear];
    animation.animationBlockingMode = NSAnimationNonblocking;
    animation.frameRate = 1000.0f;
    assert(animation.frameRate == 240.0f);
    animation.frameRate = NAN;
    assert(animation.frameRate == 240.0f);
    animation.frameRate = 60.0f;
    TimingAnimationProbe *probe = [[TimingAnimationProbe alloc] init];
    animation.delegate = probe;
    animation.progressMarks = @[@0.25f, @0.5f, @0.75f];
    [animation startAnimation];
    assert(animation.isAnimating);
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.08]];
    assert(!animation.isAnimating);
    assert(animation.currentProgress == 1.0f);
    assert(probe.endCount == 1 && probe.markCount == 3);

    animation.currentProgress = 0.5f;
    animation.animationCurve = NSAnimationEaseIn;
    assert(fabsf(animation.currentValue - 0.353553f) < 0.001f);
    animation.animationCurve = NSAnimationEaseInOut;
    assert(fabsf(animation.currentValue - 0.5f) < 0.001f);
    animation.animationCurve = NSAnimationEaseInOutExponential;
    assert(animation.currentValue > 0.0f && animation.currentValue < 1.0f);

    animation.duration = 1.0;
    [animation startAnimation];
    [animation stopAnimation];
    assert(!animation.isAnimating && probe.stopCount == 1);
    return 0;
}
