// SPDX-License-Identifier: MIT
// Cross-link and exercise NSColorWell state alongside the NSControl slice.
#import <AppKit/NSColorWell.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSImage.h>
#import "../src/NSColorWellPrivate.h"

@interface NSColorWellActionProbe : NSObject {
@public
    NSUInteger actionCount;
}
- (void)colorChanged:(id)sender;
@end

@implementation NSColorWellActionProbe
- (void)colorChanged:(id)sender
{
    (void)sender;
    actionCount++;
}
@end

int main(void)
{
    NSColorWell *well = [[NSColorWell alloc] initWithFrame:NSMakeRect(0, 0, 24, 24)];
    NSColor *color = [NSColor colorWithCalibratedRed:0.2 green:0.4 blue:0.6 alpha:1.0];
    if (well == nil || !well.isEnabled || !well.isBordered || well.isActive)
        return 1;
    well.color = color;
    if (well.color != color && well.color.redComponent != color.redComponent)
        return 2;
    well.supportsAlpha = YES;
    well.bordered = NO;
    [well activate:YES];
    if (well.isBordered || !well.isActive || well.objectValue == nil)
        return 3;

    NSColorWellActionProbe *probe = [[NSColorWellActionProbe alloc] init];
    well.target = probe;
    well.action = @selector(colorChanged:);
    NSColorPanel *panel = [NSColorPanel sharedColorPanel];
    if (panel.target != well || panel.action == NULL || panel.contentView == nil)
        return 4;
    if (!panel.showsAlpha)
        return 18;
    NSColor *continuousColor =
        [NSColor colorWithCalibratedRed:0.7 green:0.1 blue:0.3 alpha:1.0];
    panel.color = continuousColor;
    if (probe->actionCount != 1 ||
        well.color.redComponent != continuousColor.redComponent)
        return 5;

    well.continuous = NO;
    NSColor *deferredColor =
        [NSColor colorWithCalibratedRed:0.1 green:0.7 blue:0.3 alpha:1.0];
    panel.color = deferredColor;
    if (probe->actionCount != 1 ||
        well.color.greenComponent != deferredColor.greenComponent)
        return 6;
    [well deactivate];
    if (probe->actionCount != 2 || panel.target != nil)
        return 7;

    well.supportsAlpha = NO;
    well.color = [NSColor colorWithCalibratedRed:0.1 green:0.2 blue:0.3 alpha:0.25];
    if (well.color.alphaComponent != 1.0)
        return 8;
    well.showsMixedState = YES;
    well.orderColorPanelOnActivate = YES;
    well.image = [[NSImage alloc] initWithSize:NSMakeSize(8, 8)];
    if (!well.showsMixedState || !well.orderColorPanelOnActivate ||
        well.image == nil)
        return 9;
    long long style = well.colorWellStyle;
    well.colorWellStyle = 1;
    if (well.colorWellStyle != 1)
        return 21;
    well.colorWellStyle = style;
    if (well.colorWellStyle != style)
        return 21;
    NSColor *takenColor =
        [NSColor colorWithCalibratedRed:0.35 green:0.45 blue:0.55 alpha:1.0];
    [well takeColorFrom:takenColor];
    if (well.color.blueComponent != takenColor.blueComponent ||
        probe->actionCount != 3)
        return 22;
    [well _takeColorFromAndSendActionIfContinuous:takenColor];
    if (probe->actionCount != 3)
        return 23;

    long long originalMask = panel.colorMask;
    (void)[panel setColorMask:(1LL << NSColorPanelModeCMYK) |
                              (1LL << NSColorPanelModeHSB)];
    panel.mode = NSColorPanelModeCMYK;
    if (panel.mode != NSColorPanelModeCMYK ||
        panel.colorMask != ((1LL << NSColorPanelModeCMYK) |
                            (1LL << NSColorPanelModeHSB)))
        return 10;
    (void)[panel setColorMask:1LL << NSColorPanelModeHSB];
    if (panel.mode != NSColorPanelModeHSB)
        return 11;
    (void)[panel setColorMask:originalMask];
    panel.mode = NSColorPanelModeRGB;
    panel.maximumLinearExposure = 8.0;
    if (panel.maximumLinearExposure != 8.0)
        return 12;

    NSColorWell *secondWell = [[NSColorWell alloc] initWithFrame:
        NSMakeRect(30, 0, 24, 24)];
    NSColor *secondInitial = [NSColor colorWithCalibratedRed:0.8 green:0.2
                                                         blue:0.1 alpha:1.0];
    secondWell.color = secondInitial;
    secondWell.supportsAlpha = YES;
    [secondWell activate:YES];
    if (!well.isActive || !secondWell.isActive ||
        well.color.redComponent != secondInitial.redComponent ||
        !panel.showsAlpha)
        return 13;
    secondWell.supportsAlpha = NO;
    if (panel.showsAlpha)
        return 19;
    secondWell.supportsAlpha = YES;
    if (!panel.showsAlpha)
        return 20;
    NSColor *sharedColor = [NSColor colorWithCalibratedRed:0.15 green:0.35
                                                       blue:0.85 alpha:1.0];
    panel.color = sharedColor;
    if (well.color.blueComponent != sharedColor.blueComponent ||
        secondWell.color.blueComponent != sharedColor.blueComponent)
        return 14;
    [secondWell deactivate];
    if (!well.isActive || panel.target != well || !panel.showsAlpha)
        return 15;

    [NSColorWell _deactivateAllColorWells];
    if (well.isActive || secondWell.isActive || panel.target != nil ||
        panel.showsAlpha)
        return 16;
    well.enabled = NO;
    return well.isActive ? 17 : 0;
}
