// SPDX-License-Identifier: MIT
// Focused cell-model check for clamping, wrapping, and step increments.
#import <AppKit/NSStepperCell.h>

int main(void)
{
    NSStepperCell *cell = [[NSStepperCell alloc] init];
    cell.minValue = 1.0;
    cell.maxValue = 4.0;
    cell.increment = 0.5;
    cell.doubleValue = 8.0;
    if (cell.doubleValue != 4.0)
        return 1;
    cell.valueWraps = YES;
    cell.doubleValue = 4.5;
    if (cell.doubleValue != 1.0)
        return 2;
    cell.valueWraps = NO;
    cell.doubleValue = -2.0;
    NSSize size = [cell cellSizeForBounds:NSZeroRect];
    if (cell.doubleValue != 1.0 || size.width <= 0.0 || size.height <= 0.0)
        return 3;
    return 0;
}
