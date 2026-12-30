// SPDX-License-Identifier: MIT
// Batch regressions for slider interaction, stepper cell synchronization, and
// level-indicator range/tick behavior.
#import <AppKit/NSSlider.h>
#import <AppKit/NSStepper.h>
#import <AppKit/NSLevelIndicator.h>
#import <AppKit/NSCell.h>
#include <assert.h>
#include <float.h>
#include <math.h>

@interface BatchStepperCell : NSCell
@property double minimum;
@property double maximum;
@property double step;
@property signed char wraps;
@property signed char repeats;
@property NSUInteger draws;
- (void)setMinValue:(double)value;
- (void)setMaxValue:(double)value;
- (void)setIncrement:(double)value;
- (void)setValueWraps:(signed char)value;
- (void)setAutorepeat:(signed char)value;
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view;
@end

@implementation BatchStepperCell
- (void)setMinValue:(double)value { self.minimum = value; }
- (void)setMaxValue:(double)value { self.maximum = value; }
- (void)setIncrement:(double)value { self.step = value; }
- (void)setValueWraps:(signed char)value { self.wraps = value; }
- (void)setAutorepeat:(signed char)value { self.repeats = value; }
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view
{
    (void)frame;
    (void)view;
    self.draws++;
}
@end

int main(void)
{
    NSSlider *slider = [[NSSlider alloc] initWithFrame:NSMakeRect(0, 0, 120, 24)];
    slider.minimumValue = -5.0;
    slider.maximumValue = 5.0;
    slider.numberOfTickMarks = 5;
    slider.allowsTickMarkValuesOnly = YES;
    slider.value = 1.2;
    assert(slider.value == 0.0);
    assert([slider tickMarkValueAtIndex:4] == 5.0);
    assert(!NSEqualRects([slider rectOfTickMarkAtIndex:0], NSZeroRect));
    slider.incrementValue = 2.5;
    assert([slider accessibilityPerformIncrement]);
    assert(slider.value == 2.5);
    slider.vertical = YES;
    assert([slider rectOfTickMarkAtIndex:0].size.width > 0.0);

    NSStepper *stepper = [[NSStepper alloc] initWithFrame:NSMakeRect(0, 0, 18, 24)];
    stepper.minValue = 2.0;
    stepper.maxValue = 6.0;
    stepper.increment = 0.5;
    stepper.valueWraps = YES;
    stepper.autorepeat = NO;
    stepper.doubleValue = 3.0;
    BatchStepperCell *cell = [BatchStepperCell new];
    [stepper setCell:cell];
    assert(cell.minimum == 2.0 && cell.maximum == 6.0 && cell.step == 0.5);
    assert(cell.wraps && !cell.repeats && cell.doubleValue == 3.0);
    [stepper drawRect:stepper.bounds];
    assert(cell.draws == 1);
    assert([stepper hitTestForPoint:NSMakePoint(9, 18)
                    inTrackingRect:stepper.bounds inReferenceView:nil] == 1);
    assert([stepper hitTestForPoint:NSMakePoint(9, 6)
                    inTrackingRect:stepper.bounds inReferenceView:nil] == -1);
    stepper.doubleValue = 5.0;
    assert(cell.doubleValue == 5.0);

    NSLevelIndicator *level = [[NSLevelIndicator alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 12)];
    level.minValue = -DBL_MAX;
    level.maxValue = DBL_MAX;
    level.numberOfTickMarks = 3;
    level.numberOfMajorTickMarks = 2;
    level.warningValue = 0.0;
    level.criticalValue = DBL_MAX * 0.5;
    level.doubleValue = DBL_MAX * 0.75;
    assert([level tickMarkValueAtIndex:1] == 0.0);
    assert(isnan([level tickMarkValueAtIndex:3]));
    assert(level.numberOfMajorTickMarks == 2);
    level.numberOfTickMarks = 1;
    assert(level.numberOfMajorTickMarks == 1);
    return 0;
}
