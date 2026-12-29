// SPDX-License-Identifier: MIT
// Determinate state and basic animation-state fixture; rendering is not asserted.
#import <AppKit/NSProgressIndicator.h>

int main(void)
{
    NSProgressIndicator *indicator =
        [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(0, 0, 120, 12)];
    if (indicator.minValue != 0.0 || indicator.maxValue != 100.0 ||
        indicator.doubleValue != 0.0)
        return 1;

    indicator.minValue = 10.0;
    indicator.maxValue = 20.0;
    indicator.doubleValue = 24.0;
    if (indicator.doubleValue != 20.0)
        return 2;
    [indicator incrementBy:-3.0];
    if (indicator.doubleValue != 17.0)
        return 3;

    indicator.indeterminate = YES;
    if (!indicator.isIndeterminate)
        return 4;
    [indicator startAnimation:nil];
    [indicator stopAnimation:nil];
    indicator.displayedWhenStopped = YES;
    indicator.bezeled = YES;
    if (indicator.isIndeterminate || !indicator.isDisplayedWhenStopped ||
        !indicator.isBezeled)
        return 5;
    return 0;
}
