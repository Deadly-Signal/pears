// SPDX-License-Identifier: MIT
// Fixture for bounded NSColorPanel state; picker UI is intentionally excluded.
#import <AppKit/NSColorPanel.h>

int main(void)
{
    if ([NSColorPanel sharedColorPanelExists])
        return 1;
    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    if (panel == nil || panel != [NSColorPanel sharedColorPanel] ||
        ![NSColorPanel sharedColorPanelExists])
        return 2;

    NSColor *color = [NSColor colorWithCalibratedRed:0.2 green:0.4 blue:0.6 alpha:0.75];
    panel.color = color;
    panel.mode = 3;
    panel.showsAlpha = NO;
    panel.continuous = NO;
    panel.target = panel;
    panel.action = @selector(setColor:);
    if (panel.color == color || panel.color.redComponent < 0.19 ||
        panel.mode != 3 || panel.showsAlpha || panel.continuous ||
        panel.target != panel || panel.action != @selector(setColor:) ||
        panel.alpha < 0.74)
        return 3;

    [NSColorPanel setPickerMode:7];
    return panel.mode == 7 ? 0 : 4;
}
