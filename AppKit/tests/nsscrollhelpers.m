// SPDX-License-Identifier: MIT
// Verify scroll helper value storage and pocket element property round-trips.
#import <AppKit/NSScrollAnimationHelper.h>
#import <AppKit/NSScrollEdgeEffectStyle.h>
#import <AppKit/NSWindowScrollPocketElement.h>
#import <math.h>

int main(void)
{
    NSScrollAnimationHelper *helper = [[NSScrollAnimationHelper alloc] init];
    [helper changeDestinationToPoint:NSMakePoint(27.0, 41.0)];
    NSPoint target = helper.targetOrigin;
    if (fabs(target.x - 27.0) > 0.001 || fabs(target.y - 41.0) > 0.001)
        return 1;
    if ([[NSScrollEdgeEffectStyle hardStyle]
            _equivalentAccessoryBarBackgroundValue] != 2)
        return 2;
    NSWindowScrollPocketElement *element =
        [[NSWindowScrollPocketElement alloc] initWithWindow:nil
            frame:NSMakeRect(1.0, 2.0, 30.0, 40.0) style:3 cornerRadii:nil];
    if (element.style != 3 || !NSEqualRects(element.frame,
                                            NSMakeRect(1.0, 2.0, 30.0, 40.0)))
        return 3;
    return 0;
}
