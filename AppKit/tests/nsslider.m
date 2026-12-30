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
