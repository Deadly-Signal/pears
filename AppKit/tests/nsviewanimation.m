// SPDX-License-Identifier: MIT
#import <AppKit/NSViewAnimation.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSValue.h>
#include <assert.h>
#include <math.h>

int main(void)
{
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0.0, 0.0, 20.0, 30.0)];
    NSDictionary *item = @{
        NSViewAnimationTargetKey: view,
        NSViewAnimationStartFrameKey: [NSValue valueWithRect:NSMakeRect(0.0, 0.0, 20.0, 30.0)],
        NSViewAnimationEndFrameKey: [NSValue valueWithRect:NSMakeRect(40.0, 20.0, 60.0, 50.0)]
    };
    NSViewAnimation *animation = [[NSViewAnimation alloc] initWithViewAnimations:@[item]];
    animation.animationCurve = NSAnimationLinear;
    [animation startAnimation];
    [animation setCurrentProgress:0.5f];
    assert(fabs(view.frame.origin.x - 20.0) < 0.001);
    assert(fabs(view.frame.origin.y - 10.0) < 0.001);
    assert(fabs(view.frame.size.width - 40.0) < 0.001);
    [animation stopAnimation];
    return 0;
}
