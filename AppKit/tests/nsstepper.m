// SPDX-License-Identifier: MIT
#import <AppKit/NSStepper.h>
#import <Foundation/NSNumber.h>
#import <float.h>
#import <math.h>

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
    stepper.valueWraps = YES;
    stepper.increment = 5.0;
    stepper.doubleValue = 2.0;
    [stepper moveUp:nil];
    if (stepper.doubleValue != 3.0) return 4;
    [stepper moveDown:nil];
    if (stepper.doubleValue != 4.0) return 5;
    stepper.increment = 0.5;
    stepper.doubleValue = 3.0;
    if (![stepper.accessibilityValue isEqual:@(3.0)]) return 6;
    if (![stepper accessibilityPerformIncrement] || stepper.doubleValue != 3.5) return 7;
    if (![stepper accessibilityPerformDecrement] || stepper.doubleValue != 3.0) return 8;
    stepper.minValue = 0.0;
    stepper.maxValue = 10.0;
    stepper.increment = 24.0;
    stepper.doubleValue = 5.0;
    [stepper moveUp:nil];
    if (stepper.doubleValue != 9.0) return 9;
    [stepper moveDown:nil];
    if (stepper.doubleValue != 5.0) return 10;
    NSRect trackingRect = NSMakeRect(0, 0, 18, 24);
    if ([stepper hitTestForPoint:NSMakePoint(9, 18) inTrackingRect:trackingRect
                 inReferenceView:nil] != 1) return 11;
    if ([stepper hitTestForPoint:NSMakePoint(9, 6) inTrackingRect:trackingRect
                 inReferenceView:nil] != -1) return 12;
    if ([stepper hitTestForPoint:NSMakePoint(20, 6) inTrackingRect:trackingRect
                   inReferenceView:nil] != 0) return 13;
    if ([stepper hitTestForPoint:NSMakePoint(9, 12) inTrackingRect:trackingRect
                  inReferenceView:nil] != 1) return 30;
    if ([stepper hitTestForPoint:NSMakePoint(9, 0) inTrackingRect:trackingRect
                  inReferenceView:nil] != 0) return 31;
    if ([stepper hitTestForPoint:NSMakePoint(9, 6)
                  inTrackingRect:NSMakeRect(0, 0, 18, -24)
                  inReferenceView:nil] != 0) return 32;
    if ([stepper hitTestForPoint:NSMakePoint(NAN, 6) inTrackingRect:trackingRect
                  inReferenceView:nil] != 0) return 33;
    stepper.valueWraps = NO;
    stepper.doubleValue = 10.0;
    [stepper moveUp:nil];
    if (stepper.doubleValue != 10.0) return 14;
    stepper.doubleValue = 0.0;
    [stepper moveDown:nil];
    if (stepper.doubleValue != 0.0) return 15;
    stepper.objectValue = @(14.0);
    if (stepper.doubleValue != 10.0) return 21;
    stepper.objectValue = @(-3.0);
    if (stepper.doubleValue != 0.0) return 22;
    stepper.objectValue = @(6.0);
    if (stepper.doubleValue != 6.0) return 23;
    stepper.minValue = 7.0;
    if (stepper.minValue != 7.0 || stepper.maxValue != 7.0 ||
        stepper.doubleValue != 7.0) return 24;
    stepper.maxValue = 9.0;
    if (stepper.maxValue != 9.0 || stepper.minValue != 7.0) return 25;
    stepper.maxValue = 6.0;
    if (stepper.maxValue != 7.0 || stepper.minValue != 7.0) return 26;
    stepper.minValue = 3.0;
    if (stepper.minValue != 3.0 || stepper.maxValue != 7.0 ||
        stepper.doubleValue != 7.0) return 27;
    stepper.valueWraps = YES;
    stepper.increment = 20.0;
    stepper.doubleValue = 0.0;
    [stepper moveDown:nil];
    if (stepper.doubleValue != 10.0) return 16;
    stepper.doubleValue = 10.0;
    [stepper moveUp:nil];
    if (stepper.doubleValue != 0.0) return 17;
    stepper.increment = NAN;
    if (stepper.increment != 20.0) return 18;
    stepper.doubleValue = INFINITY;
    if (stepper.doubleValue != 0.0) return 19;
    stepper.enabled = NO;
    [stepper moveUp:nil];
    if (stepper.doubleValue != 0.0) return 20;
    stepper.enabled = YES;
    stepper.minValue = -DBL_MAX;
    stepper.maxValue = DBL_MAX;
    stepper.increment = DBL_MAX;
    stepper.valueWraps = YES;
    stepper.doubleValue = DBL_MAX;
    [stepper moveUp:nil];
    if (stepper.doubleValue != 0.0) return 28;
    stepper.doubleValue = -DBL_MAX;
    [stepper moveDown:nil];
    if (stepper.doubleValue != 0.0) return 29;
    return 0;
}
