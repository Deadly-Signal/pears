// SPDX-License-Identifier: MIT
// Exercise slider range/value state and inherited target/action behavior.
#import <AppKit/NSSlider.h>

@interface PearsSliderTarget : NSObject
@property (nonatomic) NSInteger calls;
- (void)changed:(id)sender;
@end

@implementation PearsSliderTarget
- (void)changed:(id)sender
{
    (void)sender;
    self.calls++;
}
@end

int main(void)
{
    NSSlider *slider = [[NSSlider alloc] initWithFrame:NSMakeRect(0, 0, 120, 24)];
    PearsSliderTarget *target = [[PearsSliderTarget alloc] init];
    if (slider == nil)
        return 1;
    // Surface/link check only; this fixture does not claim rendering compatibility.
    if (![slider respondsToSelector:@selector(drawRect:)])
        return 5;
    if (slider.knobThickness != 12.0)
        return 13;
    slider.controlSize = 1;
    if (slider.knobThickness != 10.0)
        return 19;
    slider.controlSize = 2;
    if (slider.knobThickness != 8.0)
        return 20;
    slider.controlSize = 0;
    [slider setFrameSize:NSMakeSize(10.0, 8.0)];
    if (slider.knobThickness != 5.2)
        return 14;
    [slider setFrameSize:NSMakeSize(120.0, 24.0)];

    slider.minimumValue = -2.0;
    slider.maximumValue = 8.0;
    slider.incrementValue = 0.5;
    slider.altIncrementValue = 2.0;
    slider.value = 3.25;
    slider.vertical = YES;
    slider.sliderType = 2;
    slider.numberOfTickMarks = 5;
    slider.tickMarkPosition = 1;
    if (slider.value != 3.25 || slider.minimumValue != -2.0 ||
        slider.maximumValue != 8.0 || slider.incrementValue != 0.5 ||
        slider.altIncrementValue != 2.0 ||
        !slider.isVertical || slider.sliderType != 2 ||
        slider.numberOfTickMarks != 5 || slider.tickMarkPosition != 1 ||
        [slider tickMarkValueAtIndex:2] != 3.0 ||
        [slider normalizedTickMarkValueAtIndex:4] != 1.0 ||
        [slider closestTickMarkValueToValue:3.9] != 3.0)
        return 2;
    slider.incrementValue = -1.0;
    slider.altIncrementValue = NAN;
    if (slider.incrementValue != 0.0 || slider.altIncrementValue != 0.0 ||
        [slider accessibilityPerformIncrement])
        return 18;
    slider.incrementValue = 0.5;
    slider.altIncrementValue = 2.0;
    NSRect mark = [slider rectOfTickMarkAtIndex:2];
    NSPoint markCenter = NSMakePoint(mark.origin.x + mark.size.width * 0.5,
                                     mark.origin.y + mark.size.height * 0.5);
    if (mark.size.width <= 0.0 || mark.size.height <= 0.0 ||
        [slider indexOfTickMarkAtPoint:markCenter] != 2 ||
        !NSEqualRects([slider rectOfTickMarkAtIndex:-1], NSZeroRect) ||
        [slider indexOfTickMarkAtPoint:NSMakePoint(-100.0, -100.0)] != -1)
        return 15;
    slider.vertical = YES;
    NSRect verticalMark = [slider rectOfTickMarkAtIndex:2];
    if (verticalMark.origin.x == mark.origin.x &&
        verticalMark.origin.y == mark.origin.y)
        return 16;
    slider.vertical = NO;
    slider.allowsTickMarkValuesOnly = YES;
    slider.value = 4.1;
    if (slider.value != 3.0)
        return 11;
    slider.allowsTickMarkValuesOnly = NO;
    slider.numberOfTickMarks = -3;
    if (slider.numberOfTickMarks != 0)
        return 12;
    slider.numberOfTickMarks = 5;

    slider.minValue = -4.0;
    slider.maxValue = 10.0;
    if (slider.minimumValue != -4.0 || slider.maximumValue != 10.0)
        return 6;
    slider.value = 3.0;
    slider.target = target;
    slider.action = @selector(changed:);
    if (![slider accessibilityPerformIncrement] || slider.value != 3.5 ||
        ![slider accessibilityPerformDecrement] || slider.value != 3.0 ||
        target.calls != 2)
        return 7;

    slider.value = 20.0;
    if (slider.value != 10.0)
        return 3;
    slider.minimumValue = 12.0;
    if (slider.minimumValue != 12.0 || slider.maximumValue != 12.0 ||
        slider.value != 12.0)
        return 8;
    slider.minimumValue = NAN;
    slider.maximumValue = NAN;
    if (slider.minimumValue != 12.0 || slider.maximumValue != 12.0 ||
        slider.value != 12.0)
        return 17;
    slider.minimumValue = -2.0;
    slider.maximumValue = 8.0;
    slider.value = 4.0;
    slider.incrementValue = 0.0;
    slider.altIncrementValue = 2.0;
    if (![slider accessibilityPerformIncrement] || slider.value != 6.0 ||
        ![slider accessibilityPerformDecrement] || slider.value != 4.0)
        return 9;
    double savedValue = slider.value;
    slider.value = INFINITY;
    if (slider.value != savedValue)
        return 10;
    [slider performClick:nil];
    return target.calls == 5 ? 0 : 4;
}
