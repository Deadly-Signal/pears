// SPDX-License-Identifier: MIT
// Exercise accessory layout-facing properties and slider value behaviors.
#import <AppKit/NSSlider.h>
#import <AppKit/NSSliderAccessory.h>
#import <AppKit/NSSliderAccessoryBehavior.h>

int main(void)
{
    NSSlider *slider = [[NSSlider alloc] initWithFrame:NSMakeRect(0, 0, 100, 20)];
    NSSliderAccessory *accessory = [[NSSliderAccessory alloc] init];
    if (slider == nil || accessory == nil)
        return 1;
    slider.minimumValue = 0.0;
    slider.maximumValue = 10.0;
    slider.incrementValue = 2.0;
    slider.value = 4.0;
    accessory.enclosingSlider = slider;
    accessory.behavior = [NSSliderAccessoryBehavior valueStepBehavior];
    if (!accessory.isEnabled || ![accessory accessibilityPerformPress] ||
        slider.value != 6.0 || !accessory.repeatsOnLongPress)
        return 2;
    accessory.behavior = [NSSliderAccessoryBehavior valueResetBehavior];
    if (![accessory accessibilityPerformPress] || slider.value != 0.0)
        return 3;
    accessory.enabled = NO;
    if ([accessory accessibilityPerformPress])
        return 4;
    return 0;
}
