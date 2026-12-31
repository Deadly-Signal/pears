// SPDX-License-Identifier: MIT
// Regression coverage for small-control range, tick, rating, and accessibility behavior.
#import <AppKit/NSSlider.h>
#import <AppKit/NSStepper.h>
#import <AppKit/NSLevelIndicator.h>
#import <Foundation/NSNumber.h>
#include <assert.h>
#include <math.h>

@interface NSLevelIndicator (SmallControlsAccessibilityTest)
- (id)accessibilityValue;
- (void)accessibilitySetValueAttribute:(id)value;
@end

int main(void)
{
    NSSlider *slider = [[NSSlider alloc] initWithFrame:NSMakeRect(0, 0, 120, 24)];
    slider.minimumValue = -10.0;
    slider.maximumValue = 10.0;
    slider.numberOfTickMarks = 5;
    slider.allowsTickMarkValuesOnly = YES;
    slider.value = 2.4;
    assert(slider.value == 0.0);
    assert([slider tickMarkValueAtIndex:2] == 0.0);
    assert([slider indexOfTickMarkAtPoint:NSMakePoint(60, 12)] >= 0);
    slider.incrementValue = 2.0;
    assert([slider accessibilityPerformIncrement]);
    assert(slider.value == 2.0);
    slider.enabled = NO;
    assert(![slider accessibilityPerformIncrement]);

    NSStepper *stepper = [[NSStepper alloc] initWithFrame:NSMakeRect(0, 0, 18, 24)];
    stepper.minValue = 1.0;
    stepper.maxValue = 3.0;
    stepper.increment = 1.0;
    stepper.valueWraps = YES;
    stepper.doubleValue = 3.0;
    [stepper moveUp:nil];
    assert(stepper.doubleValue == 1.0);
    assert([stepper hitTestForPoint:NSMakePoint(9, 18)
                    inTrackingRect:stepper.bounds inReferenceView:nil] == 1);

    NSLevelIndicator *level = [[NSLevelIndicator alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 12)];
    level.minValue = 0.0;
    level.maxValue = 5.0;
    level.warningValue = 3.0;
    level.criticalValue = 4.0;
    level.numberOfTickMarks = 5;
    level.numberOfMajorTickMarks = 3;
    level.levelIndicatorStyle = NSRatingLevelIndicatorStyle;
    level.doubleValue = 4.0;
    assert([level tickMarkValueAtIndex:2] == 2.5);
    assert(isnan([level tickMarkValueAtIndex:5]));
    assert([level accessibilityValue] != nil);
    level.editable = YES;
    [level accessibilitySetValueAttribute:@2.0];
    assert(level.doubleValue == 2.0);
    return 0;
}
