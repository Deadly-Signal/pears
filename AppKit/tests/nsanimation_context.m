// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSRunLoop.h>
#include <assert.h>

int main(void)
{
    __block BOOL changed = NO;
    __block BOOL completed = NO;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        assert([NSAnimationContext currentContext] == context);
        context.duration = 0.4;
        context.allowsImplicitAnimation = YES;
        changed = YES;
    } completionHandler:^{
        completed = YES;
    }];
    assert(changed);
    /* Completion is queued on the main queue after the synchronous group. */
    assert(!completed);

    __block BOOL animationCompleted = NO;
    NSAnimation *animation = [[NSAnimation alloc] initWithDuration:1.0
        animationCurve:NSAnimationLinear];
    animation.animationBlockingMode = NSAnimationNonblocking;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *outer) {
        outer.allowsImplicitAnimation = YES;
        outer.duration = 0.03;
        [NSAnimationContext beginGrouping];
        NSAnimationContext *inner = [NSAnimationContext currentContext];
        inner.allowsImplicitAnimation = YES;
        inner.duration = 0.03;
        [animation startAnimation];
        [NSAnimationContext endGrouping];
    } completionHandler:^{
        animationCompleted = YES;
    }];
    assert(animation.isAnimating);
    assert(!animationCompleted);
    [[NSRunLoop currentRunLoop] runUntilDate:
        [NSDate dateWithTimeIntervalSinceNow:0.08]];
    assert(!animation.isAnimating && animationCompleted);
    return 0;
}
