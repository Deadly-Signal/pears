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

    slider.minimumValue = -2.0;
    slider.maximumValue = 8.0;
    slider.incrementValue = 0.5;
    slider.value = 3.25;
    slider.vertical = YES;
    slider.sliderType = 2;
    if (slider.value != 3.25 || slider.minimumValue != -2.0 ||
        slider.maximumValue != 8.0 || slider.incrementValue != 0.5 ||
        !slider.isVertical || slider.sliderType != 2)
        return 2;

    slider.value = 20.0;
    if (slider.value != 8.0)
        return 3;
    slider.target = target;
    slider.action = @selector(changed:);
    [slider performClick:nil];
    return target.calls == 1 ? 0 : 4;
}
