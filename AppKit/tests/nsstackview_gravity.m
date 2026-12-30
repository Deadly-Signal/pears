// SPDX-License-Identifier: MIT
// Verify gravity-area placement, hidden detachment and baseline metrics.
#import <AppKit/NSStackView.h>
#include <math.h>

static BOOL close_enough(double lhs, double rhs)
{
    return fabs(lhs - rhs) < 0.01;
}

int main(void)
{
    NSStackView *stack = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 300.0, 50.0)];
    stack.distribution = NSStackViewDistributionGravityAreas;
    stack.spacing = 10.0;
    NSView *leading = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 40, 20)];
    NSView *center = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 30, 20)];
    NSView *trailing = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 50, 20)];
    [stack addView:leading inGravity:NSStackViewGravityLeading];
    [stack addView:center inGravity:NSStackViewGravityCenter];
    [stack addView:trailing inGravity:NSStackViewGravityTrailing];

    if (!close_enough(leading.frame.origin.x, 0.0) ||
        !close_enough(center.frame.origin.x, 135.0) ||
        !close_enough(trailing.frame.origin.x, 250.0))
        return 1;

    stack.detachesHiddenViews = 1;
    center.hidden = 1;
    if (center.superview != nil || stack.detachedViews.count != 1)
        return 2;
    center.hidden = 0;
    if (center.superview != stack || stack.detachedViews.count != 0)
        return 3;

    stack.baselineRelativeArrangement = 1;
    if (!stack.isBaselineRelativeArrangement ||
        !isfinite([stack firstBaselineOffsetFromTop]) ||
        !isfinite([stack lastBaselineOffsetFromBottom]))
        return 4;
    return 0;
}
