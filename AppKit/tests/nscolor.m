// SPDX-License-Identifier: MIT
// Cross-build/link fixture for solid-color construction and drawing.
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <CoreGraphics/CGContext.h>

@interface NSColor (NSColorSwatchFixture)
- (void)drawSwatchInRect:(NSRect)rect;
@end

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
    if ([NSColor controlTextColor] != [NSColor controlTextColor] ||
        [NSColor windowBackgroundColor] != [NSColor windowBackgroundColor] ||
        [NSColor blackColor] != [NSColor blackColor] ||
        [NSColor clearColor] != [NSColor clearColor])
        return 8;
    NSColor *yellow = [NSColor colorWithCalibratedHue:1.0 / 6.0 saturation:1.0
        brightness:1.0 alpha:1.0];
    NSColor *wrappedHue = [NSColor colorWithCalibratedHue:-5.0 / 6.0 saturation:1.0
        brightness:1.0 alpha:1.0];
    NSColor *clampedHSB = [NSColor colorWithCalibratedHue:1.0 / 3.0 saturation:2.0
        brightness:0.5 alpha:2.0];
    if (yellow.redComponent != 1.0 || yellow.greenComponent != 1.0 ||
        yellow.blueComponent != 0.0 || ![yellow isEqual:wrappedHue] ||
        clampedHSB.greenComponent != 0.5 || clampedHSB.alphaComponent != 1.0)
        return 7;
    double hue, saturation, brightness, alpha;
    [color getHue:&hue saturation:&saturation brightness:&brightness alpha:&alpha];
    if (hue < 0.58 || hue > 0.60 || saturation < 0.65 || brightness != 0.6 || alpha != 0.8)
        return 4;
    double components[4];
    [color getComponents:components];
    if (components[0] != 0.2 || components[3] != 0.8 ||
        color.numberOfComponents != 4 || color.whiteComponent != 0.4)
        return 5;
    NSColor *transparent = [color colorWithAlphaComponent:0.25];
    NSColor *mixed = [color blendedColorWithFraction:0.5 ofColor:[NSColor whiteColor]];
    if (transparent.alphaComponent != 0.25 || mixed.redComponent != 0.6 ||
        ![color isEqual:[NSColor colorWithCalibratedRed:0.2 green:0.4 blue:0.6 alpha:0.8]] ||
        color.hash != [NSColor colorWithCalibratedRed:0.2 green:0.4 blue:0.6 alpha:0.8].hash)
        return 6;
    // setFill/setStroke are also safe without an installed graphics context.
    [color setFill];
    [color setStroke];
    [color drawSwatchInRect:NSMakeRect(0, 0, 10, 10)];
    unsigned char pixels[16] = {0};
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef bitmap = colorSpace == NULL ? NULL : CGBitmapContextCreate(
        pixels, 2, 2, 8, 8, colorSpace,
        kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    if (colorSpace != NULL)
        CGColorSpaceRelease(colorSpace);
    if (bitmap == NULL)
        return 9;
    NSGraphicsContext *priorContext = [NSGraphicsContext currentContext];
    NSGraphicsContext *bitmapContext = [[NSGraphicsContext alloc]
        initWithCGContext:bitmap];
    if (bitmapContext == nil) {
        CGContextRelease(bitmap);
        return 10;
    }
    [NSGraphicsContext setCurrentContext:bitmapContext];
    [[NSColor colorWithCalibratedRed:1.0 green:0.0 blue:0.0 alpha:0.5]
        drawSwatchInRect:NSMakeRect(0, 0, 2, 2)];
    [NSGraphicsContext setCurrentContext:priorContext];
    CGContextRelease(bitmap);
    if (pixels[0] <= pixels[1] || pixels[1] == 0 ||
        pixels[1] != pixels[2] || pixels[3] != 255)
        return 11;
    NSRectFill(NSMakeRect(0, 0, 10, 10));
    NSFrameRect(NSMakeRect(0, 0, 10, 10));
    return 0;
}
