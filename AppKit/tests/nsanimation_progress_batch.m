// SPDX-License-Identifier: MIT
// Combined timing, chaining, and progress-indicator regression checks.
#import <AppKit/NSAnimation.h>
#import <AppKit/NSProgressIndicator.h>
#import <AppKit/NSAccessibility.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSString.h>
#include <assert.h>
#include <math.h>

@interface BatchAnimationProbe : NSObject <NSAnimationDelegate>
@property (nonatomic) NSUInteger marks;
@property (nonatomic) NSUInteger ends;
@end

@implementation BatchAnimationProbe
- (void)animation:(NSAnimation *)animation didReachProgressMark:(float)mark
{
    (void)animation;
    assert(mark >= 0.0f && mark <= 1.0f);
    self.marks++;
}
- (void)animationDidEnd:(NSAnimation *)animation
{
    (void)animation;
    self.ends++;
}
@end

int main(void)
{
    NSAnimation *animation = [[NSAnimation alloc] initWithDuration:0.06
        animationCurve:NSAnimationEaseInOut];
    animation.animationBlockingMode = NSAnimationNonblocking;
    animation.progressMarks = @[@0.0f, @0.25f, @0.75f, @1.0f];
    BatchAnimationProbe *probe = [[BatchAnimationProbe alloc] init];
    animation.delegate = probe;
    [animation startAnimation];
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.1]];
    assert(!animation.isAnimating);
    assert(probe.marks == 4 && probe.ends == 1);
    assert(animation.currentValue == 1.0f);

    NSProgressIndicator *indicator =
        [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(0, 0, 100, 12)];
    indicator.minValue = 10.0;
    indicator.maxValue = 30.0;
    indicator.doubleValue = 20.0;
    assert(fabs(NSWidth([indicator _barRect]) - 50.0) < 0.001);
    assert([indicator.accessibilityRoleAttribute
        isEqualToString:NSAccessibilityProgressIndicatorRole]);
    assert([indicator.accessibilityValueAttribute doubleValue] == 0.5);
    assert([indicator.accessibilityMinValueAttribute doubleValue] == 0.0);
    assert([indicator.accessibilityMaxValueAttribute doubleValue] == 1.0);

    indicator.displayedWhenStopped = NO;
    indicator.indeterminate = YES;
    [indicator startAnimation:nil];
    assert([indicator _isAnimating] && ![indicator _isEffectivelyHidden]);
    [indicator animate:nil];
    [indicator stopAnimation:nil];
    assert(![indicator _isAnimating] && [indicator _isEffectivelyHidden]);
    return 0;
}
