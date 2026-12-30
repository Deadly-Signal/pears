// SPDX-License-Identifier: MIT
// Stepper cell synchronization and tracking state follow the control value.
#import <AppKit/NSStepper.h>
#import <AppKit/NSCell.h>

@interface NSStepper (StepperCellFixture)
- (void)setCell:(NSCell *)cell;
- (void)setHighlighted:(signed char)highlighted;
- (signed char)isHighlighted;
@end

@interface StepperTrackingCell : NSCell
@property (nonatomic) double minimum;
@property (nonatomic) double maximum;
@property (nonatomic) double step;
@property (nonatomic) signed char wraps;
@property (nonatomic) signed char repeats;
@property (nonatomic) NSUInteger drawCount;
- (void)setMinValue:(double)value;
- (void)setMaxValue:(double)value;
- (void)setIncrement:(double)value;
- (void)setValueWraps:(signed char)value;
- (void)setAutorepeat:(signed char)value;
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view;
@end

@implementation StepperTrackingCell
- (void)setMinValue:(double)value { self.minimum = value; }
- (void)setMaxValue:(double)value { self.maximum = value; }
- (void)setIncrement:(double)value { self.step = value; }
- (void)setValueWraps:(signed char)value { self.wraps = value; }
- (void)setAutorepeat:(signed char)value { self.repeats = value; }
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view
{
    (void)frame;
    (void)view;
    self.drawCount++;
}
@end

int main(void)
{
    NSStepper *stepper = [[NSStepper alloc] initWithFrame:NSMakeRect(0, 0, 18, 24)];
    StepperTrackingCell *cell = [StepperTrackingCell new];
    stepper.minValue = 2.0;
    stepper.maxValue = 8.0;
    stepper.increment = 0.5;
    stepper.valueWraps = YES;
    stepper.autorepeat = NO;
    stepper.doubleValue = 4.0;
    [stepper setCell:cell];
    if (cell.minimum != 2.0 || cell.maximum != 8.0 || cell.step != 0.5 ||
        !cell.wraps || cell.repeats || cell.doubleValue != 4.0)
        return 1;
    [stepper drawRect:stepper.bounds];
    if (cell.drawCount != 1) return 2;
    stepper.doubleValue = 5.0;
    if (cell.doubleValue != 5.0) return 3;
    [stepper setHighlighted:YES];
    if (!stepper.isHighlighted) return 4;
    [stepper setHighlighted:NO];
    if (stepper.isHighlighted) return 5;
    return 0;
}
