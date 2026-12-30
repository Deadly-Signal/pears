// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#include <assert.h>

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
    return 0;
}
