// SPDX-License-Identifier: MIT
#import <AppKit/NSSlider.h>
#import <AppKit/NSEvent.h>
#import <assert.h>
#import <math.h>

int main(void)
{
    NSSlider *slider = [[NSSlider alloc] initWithFrame:NSMakeRect(0, 0, 120, 24)];
    slider.minimumValue = 0.0;
    slider.maximumValue = 10.0;
    slider.action = @selector(description);
    slider.target = nil;
    slider.incrementValue = 1.0;
    slider.numberOfTickMarks = 6;
    slider.allowsTickMarkValuesOnly = YES;
    slider.value = 3.1;
    assert(slider.value == 4.0);
    assert(fabs([slider tickMarkValueAtIndex:5] - 10.0) < 0.001);
    assert([slider indexOfTickMarkAtPoint:NSMakePoint(48.0, 5.0)] >= 0);

    slider.value = 0.0;
    slider.altIncrementValue = 2.0;
    assert([slider accessibilityPerformIncrement]);
    assert(slider.value == 2.0);
    slider.maximumValue = 1.0;
    assert(slider.value == 1.0);

    slider.vertical = YES;
    assert([slider rectOfTickMarkAtIndex:0].size.width > 0.0);
    return 0;
}
