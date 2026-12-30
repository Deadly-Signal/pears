// SPDX-License-Identifier: MIT
// Determinate state and basic animation-state fixture; rendering is not asserted.
#import <AppKit/NSProgressIndicator.h>
#import <Foundation/NSProgress.h>
#include <float.h>
#include <math.h>

int main(void)
{
    NSProgressIndicator *indicator =
        [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(0, 0, 120, 12)];
    NSSize intrinsicSize = indicator.intrinsicContentSize;
    if (intrinsicSize.width != -1.0 ||
        intrinsicSize.height != 12.0)
        return 38;
    if (indicator.minValue != 0.0 || indicator.maxValue != 100.0 ||
        indicator.doubleValue != 0.0)
        return 1;

    indicator.minValue = 10.0;
    indicator.maxValue = 20.0;
    indicator.doubleValue = 24.0;
    if (indicator.doubleValue != 20.0)
        return 2;
    indicator.maxValue = 15.0;
    if (indicator.doubleValue != 15.0)
        return 24;
    indicator.minValue = 16.0;
    if (indicator.minValue != 16.0 || indicator.maxValue != 16.0 ||
        indicator.doubleValue != 16.0)
        return 25;
    indicator.minValue = 10.0;
    indicator.maxValue = 20.0;
    [indicator incrementBy:-3.0];
    if (indicator.doubleValue != 17.0)
        return 3;
    [indicator incrementBy:DBL_MAX];
    if (indicator.doubleValue != 20.0)
        return 9;
    [indicator incrementBy:-DBL_MAX];
    if (indicator.doubleValue != 10.0)
        return 10;
    indicator.doubleValue = NAN;
    indicator.minValue = INFINITY;
    indicator.maxValue = -INFINITY;
    if (indicator.minValue != 10.0 || indicator.maxValue != 20.0 ||
        indicator.doubleValue != 10.0)
        return 26;

    /* Finite endpoints must remain usable even when their subtraction would
     * overflow a double during rendering's normalized fraction calculation. */
    indicator.minValue = -DBL_MAX;
    indicator.maxValue = DBL_MAX;
    indicator.doubleValue = 0.0;
    if (indicator.minValue != -DBL_MAX || indicator.maxValue != DBL_MAX ||
        indicator.doubleValue != 0.0)
        return 18;

    indicator.indeterminate = YES;
    if (!indicator.isIndeterminate || indicator.style !=
                                          NSProgressIndicatorSpinningStyle)
        return 4;
    [indicator startAnimation:nil];
    if (!indicator.isIndeterminate || indicator.isDisplayedWhenStopped ||
        ![indicator _isAnimating] || [indicator _isEffectivelyHidden])
        return 5;
    [indicator startAnimation:nil];
    if (!indicator.isIndeterminate)
        return 27;
    /* Hiding-on-stop changes apply immediately, even while animation runs. */
    indicator.displayedWhenStopped = YES;
    if (!indicator.isDisplayedWhenStopped || ![indicator _isAnimating] ||
        [indicator _isEffectivelyHidden])
        return 22;
    indicator.displayedWhenStopped = NO;
    if (indicator.isDisplayedWhenStopped || ![indicator _isAnimating] ||
        [indicator _isEffectivelyHidden])
        return 23;
    indicator.usesThreadedAnimation = YES;
    if (!indicator.usesThreadedAnimation || !indicator.isIndeterminate)
        return 20;
    indicator.usesThreadedAnimation = NO;
    if (indicator.usesThreadedAnimation || !indicator.isIndeterminate)
        return 21;
    [indicator stopAnimation:nil];
    if (!indicator.isIndeterminate || indicator.isDisplayedWhenStopped ||
        [indicator _isAnimating] || ![indicator _isEffectivelyHidden])
        return 6;
    [indicator stopAnimation:nil];
    if (!indicator.isIndeterminate || indicator.isDisplayedWhenStopped)
        return 28;
    /* Changing style while running to spinning must restore the live animation
     * state; switching to a determinate style must stop it. */
    indicator.style = NSProgressIndicatorSpinningStyle;
    [indicator startAnimation:nil];
    indicator.style = NSProgressIndicatorBarStyle;
    if (indicator.isIndeterminate || indicator.isDisplayedWhenStopped)
        return 29;
    [indicator stopAnimation:nil];
    indicator.displayedWhenStopped = YES;
    indicator.style = NSProgressIndicatorSpinningStyle;
    if (!indicator.isIndeterminate || !indicator.isDisplayedWhenStopped)
        return 30;
    indicator.style = NSProgressIndicatorBarStyle;
    if (indicator.isIndeterminate || !indicator.isDisplayedWhenStopped)
        return 31;
    indicator.displayedWhenStopped = YES;
    indicator.bezeled = YES;
    indicator.controlSize = 2;
    if (!indicator.isIndeterminate || !indicator.isDisplayedWhenStopped ||
        indicator.controlSize != 2 ||
        !indicator.isBezeled)
        return 7;
    intrinsicSize = indicator.intrinsicContentSize;
    if (intrinsicSize.width != -1.0 ||
        intrinsicSize.height != 16.0)
        return 39;
    indicator.indeterminate = NO;
    indicator.minValue = 0.0;
    indicator.maxValue = 100.0;
    indicator.doubleValue = 50.0;
    NSRect trackRect = [indicator _trackRect];
    NSRect barRect = [indicator _barRect];
    if (NSMinX(trackRect) != 1.0 || NSMinY(trackRect) != 3.4 ||
        fabs(NSWidth(trackRect) - 118.0) > 0.0001 ||
        fabs(NSHeight(trackRect) - 5.2) > 0.0001 ||
        fabs(NSWidth(barRect) - NSWidth(trackRect) * 0.5) > 0.0001 ||
        NSHeight(barRect) != NSHeight(trackRect))
        return 32;
    indicator.controlSize = 0;
    trackRect = [indicator _trackRect];
    if (NSMinY(trackRect) != 1.0 || NSHeight(trackRect) != 10.0)
        return 33;
    indicator.bezeled = NO;
    trackRect = [indicator _trackRect];
    if (NSMinX(trackRect) != 0.0 || NSMinY(trackRect) != 0.0 ||
        NSHeight(trackRect) != 12.0)
        return 34;
    indicator.doubleValue = 0.0;
    barRect = [indicator _barRect];
    if (NSWidth(barRect) != 0.0)
        return 35;

    indicator.animationDelay = 0.0;
    [indicator startAnimation:nil];
    [indicator stopAnimation:nil];
    indicator.animationDelay = DBL_MIN;
    [indicator startAnimation:nil];
    if (indicator.animationDelay != DBL_MIN)
        return 19;
    [indicator stopAnimation:nil];
    indicator.indeterminate = NO;
    if (indicator.isIndeterminate || indicator.style != NSProgressIndicatorBarStyle)
        return 8;

    NSProgress *progress = [NSProgress progressWithTotalUnitCount:100];
    progress.completedUnitCount = 25;
    indicator.minValue = -10.0;
    indicator.maxValue = 10.0;
    indicator.doubleValue = 0.0;
    indicator.observedProgress = progress;
    if (indicator.isIndeterminate || indicator.minValue != 0.0 ||
        indicator.maxValue != 100.0 || indicator.doubleValue != 25.0)
        return 11;

    progress.completedUnitCount = 60;
    if (indicator.doubleValue != 60.0)
        return 12;
    progress.totalUnitCount = 0;
    if (!indicator.isIndeterminate || indicator.doubleValue != 60.0)
        return 36;
    progress.totalUnitCount = 100;
    if (indicator.isIndeterminate || indicator.doubleValue != 60.0)
        return 37;

    NSProgress *replacement = [NSProgress progressWithTotalUnitCount:200];
    replacement.completedUnitCount = 50;
    indicator.observedProgress = replacement;
    if (indicator.doubleValue != 25.0)
        return 13;

    progress.completedUnitCount = 90;
    if (indicator.doubleValue != 25.0)
        return 14;

    replacement.totalUnitCount = 0;
    if (!indicator.isIndeterminate)
        return 15;
    replacement.totalUnitCount = 200;
    if (indicator.isIndeterminate || indicator.doubleValue != 45.0)
        return 16;

    indicator.observedProgress = nil;
    replacement.completedUnitCount = 100;
    if (indicator.observedProgress != nil || indicator.doubleValue != 45.0)
        return 17;
    return 0;
}
