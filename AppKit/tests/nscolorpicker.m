// SPDX-License-Identifier: MIT
#import <AppKit/NSColorPicker.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColorScaleSlider.h>
#import <AppKit/NSSlider.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    NSColorPickerSliders *picker = [[NSColorPickerSliders alloc]
        initWithPickerMask:0xff colorPanel:panel];
    if (![picker supportsMode:NSColorPanelModeGray] ||
        ![picker supportsMode:NSColorPanelModeRGB] ||
        ![picker supportsMode:NSColorPanelModeHSB] ||
        [picker supportsMode:NSColorPanelModeCMYK])
        return 1;
    NSColor *source = [NSColor colorWithCalibratedRed:0.25 green:0.5
                                                 blue:0.75 alpha:1.0];
    panel.color = source;
    panel.mode = NSColorPanelModeGray;
    if (panel.contentView == nil || panel.mode != NSColorPanelModeGray)
        return 5;
    panel.mode = NSColorPanelModeRGB;
    [picker setMode:NSColorPanelModeRGB];
    NSView *view = [picker provideNewView:YES];
    if (view == nil || view.subviews.count != 3)
        return 2;
    NSSlider *red = (NSSlider *)view.subviews[0];
    NSSlider *green = (NSSlider *)view.subviews[1];
    NSSlider *blue = (NSSlider *)view.subviews[2];
    if (red.doubleValue < 0.24 || red.doubleValue > 0.26 ||
        green.doubleValue < 0.49 || green.doubleValue > 0.51 ||
        blue.doubleValue < 0.74 || blue.doubleValue > 0.76)
        return 3;
    [picker setMode:NSColorPanelModeHSB];
    if (picker.currentMode != NSColorPanelModeHSB)
        return 4;
    [panel attachColorList:nil];
    return 0;
}
