// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSDate.h>
#include <assert.h>

@interface AnimationProbe : NSObject <NSAnimationDelegate>
@property (nonatomic) BOOL allowStart;
@property (nonatomic) NSUInteger starts;
@property (nonatomic) NSUInteger stops;
@property (nonatomic) NSUInteger ends;
@property (nonatomic) NSUInteger marks;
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
    NSAnimation *animation = [[NSAnimation alloc] initWithDuration:2.5
                                                    animationCurve:NSAnimationLinear];
    assert(animation.duration == 2.5);
    assert(animation.frameRate == 60.0f);
    assert(animation.currentProgress == 0.0f);
    assert(animation.currentValue == 0.0f);
    animation.currentProgress = 0.4f;
    assert(animation.currentValue == 0.4f);
    animation.animationCurve = NSAnimationEaseIn;
    assert(animation.currentValue > 0.159f && animation.currentValue < 0.161f);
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

    animation.duration = 1.0;
    [animation startAnimation];
    [animation stopAnimation];
    assert(!animation.isAnimating && probe.stops == 1);

    probe.allowStart = NO;
    [animation startAnimation];
    assert(!animation.isAnimating && probe.starts == 3);
    return 0;
}
