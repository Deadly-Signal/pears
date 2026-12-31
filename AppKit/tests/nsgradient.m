// SPDX-License-Identifier: MIT
#import <AppKit/NSGradient.h>

int main(void)
{
    NSColor *red = [NSColor colorWithDeviceRed:1 green:0 blue:0 alpha:1];
    NSColor *blue = [NSColor colorWithDeviceRed:0 green:0 blue:1 alpha:1];
    NSGradient *gradient = [[NSGradient alloc]
        initWithStartingColor:red endingColor:blue];
    if (gradient == nil || gradient.numberOfColorStops != 2 ||
        gradient.colorSpace == nil)
        return 1;
    CGFloat location = -1.0;
    NSColor *stop = nil;
    [gradient getColor:&stop location:&location atIndex:1];
    if (stop != blue || location != 1.0) return 2;
    NSColor *middle = [gradient interpolatedColorAtLocation:0.5];
    if (middle == nil || middle.redComponent < 0.45 ||
        middle.redComponent > 0.55 || middle.blueComponent < 0.45 ||
        middle.blueComponent > 0.55)
        return 3;
    if ([gradient interpolatedColorAtLocation:NAN] != nil) return 4;
    return 0;
}
