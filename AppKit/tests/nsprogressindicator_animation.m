// SPDX-License-Identifier: MIT
// Animation lifecycle and rendering geometry checks for NSProgressIndicator.
#import <AppKit/NSProgressIndicator.h>
#include <math.h>

int main(void)
{
    NSProgressIndicator *indicator =
        [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(0, 0, 120, 12)];
    indicator.displayedWhenStopped = YES;
    indicator.minValue = -20.0;
    indicator.maxValue = 80.0;
    indicator.doubleValue = 30.0;

    NSRect bar = [indicator _barRect];
    if (fabs(NSWidth(bar) - 60.0) > 0.0001 ||
        fabs(NSHeight(bar) - 12.0) > 0.0001)
        return 1;

    indicator.indeterminate = YES;
    if (indicator.style != NSProgressIndicatorSpinningStyle ||
        !indicator.isDisplayedWhenStopped || [indicator _isAnimating])
        return 2;
    [indicator startAnimation:nil];
    if (![indicator _isAnimating] || [indicator _isEffectivelyHidden])
        return 3;

    [indicator animate:nil];
    indicator.controlSize = 2;
    indicator.spinningTint = 1;
    indicator.usesThreadedAnimation = YES;
    if (![indicator _isAnimating] || [indicator _isEffectivelyHidden] ||
        indicator.controlSize != 2 || indicator.spinningTint != 1)
        return 4;

    indicator.indeterminate = NO;
    if (indicator.isIndeterminate || [indicator _isAnimating] ||
        [indicator _isEffectivelyHidden])
        return 5;
    [indicator stopAnimation:nil];

    indicator.indeterminate = YES;
    [indicator startAnimation:nil];
    [indicator stopAnimation:nil];
    if ([indicator _isAnimating] || [indicator _isEffectivelyHidden] ||
        !indicator.isDisplayedWhenStopped)
        return 6;

    indicator.displayedWhenStopped = NO;
    if (![indicator _isEffectivelyHidden])
        return 7;
    return 0;
}
