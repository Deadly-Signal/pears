// SPDX-License-Identifier: MIT
// Cross-build/link fixture for solid-color construction and drawing.
#import <AppKit/NSColor.h>

int main(void)
{
    NSColor *color = [NSColor colorWithCalibratedRed:0.2 green:0.4 blue:0.6 alpha:0.8];
    if (color.redComponent != 0.2 || color.greenComponent != 0.4 ||
        color.blueComponent != 0.6 || color.alphaComponent != 0.8)
        return 1;
    if ([NSColor clearColor].alphaComponent != 0.0 ||
        [NSColor blackColor].redComponent != 0.0 ||
        [NSColor whiteColor].blueComponent != 1.0)
        return 2;
    if ([NSColor controlTextColor].redComponent >= 0.5 ||
        [NSColor selectedControlTextColor].redComponent != 1.0 ||
        [NSColor controlBackgroundColor].alphaComponent != 1.0 ||
        [NSColor windowBackgroundColor].blueComponent < 0.9)
        return 3;
    [color setFill];
    [color setStroke];
    NSRectFill(NSMakeRect(0, 0, 10, 10));
    NSFrameRect(NSMakeRect(0, 0, 10, 10));
    return 0;
}
