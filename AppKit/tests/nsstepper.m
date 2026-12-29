// SPDX-License-Identifier: MIT
#import <AppKit/NSStepper.h>

int main(void)
{
    NSStepper *stepper = [[NSStepper alloc] initWithFrame:NSMakeRect(0, 0, 18, 24)];
    stepper.minValue = 2.0;
    stepper.maxValue = 4.0;
    stepper.increment = 0.5;
    stepper.doubleValue = 3.0;
    [stepper moveUp:nil];
    if (stepper.doubleValue != 3.5) return 1;
    stepper.valueWraps = YES;
    stepper.doubleValue = 4.0;
    [stepper moveUp:nil];
    if (stepper.doubleValue != 2.0) return 2;
    stepper.valueWraps = NO;
    [stepper moveDown:nil];
    if (stepper.doubleValue != 2.0) return 3;
    return 0;
}
