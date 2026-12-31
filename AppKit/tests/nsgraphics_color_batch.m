// SPDX-License-Identifier: MIT
// Batch fixture for graphics-state adoption and color swatch rendering.
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGBitmapContext.h>
#import <CoreGraphics/CGColorSpace.h>
#import <CoreGraphics/CGContext.h>

@interface NSColor (NSGraphicsColorBatchSwatch)
- (void)drawSwatchInRect:(NSRect)rect;
@end

int main(void)
{
    unsigned char pixels[8 * 8 * 4] = {0};
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    CGContextRef raw = colorSpace == NULL ? NULL : CGBitmapContextCreate(
        pixels, 8, 8, 8, 8 * 4, colorSpace,
        kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    if (colorSpace != NULL)
        CGColorSpaceRelease(colorSpace);
    if (raw == NULL)
        return 1;

    NSGraphicsContext *context = [[NSGraphicsContext alloc] initWithCGContext:raw];
    context.patternPhase = CGPointMake(2.0, -3.0);
    context.shouldAntialias = 0;
    context.imageInterpolation = 2;
    context.compositingOperation = 1;
    context.colorRenderingIntent = 2;
    if (context.patternPhase.x != 2.0 || context.patternPhase.y != -3.0 ||
        context.shouldAntialias != 0 || context.imageInterpolation != 2 ||
        context.compositingOperation != 1 || context.colorRenderingIntent != 2)
        return 2;

    [NSGraphicsContext setCurrentContext:context];
    [context saveGraphicsState];
    context.patternPhase = CGPointMake(7.0, 9.0);
    context.shouldAntialias = 1;
    context.compositingOperation = 0;
    [context restoreGraphicsState];
    if (context.patternPhase.x != 2.0 || context.patternPhase.y != -3.0 ||
        context.shouldAntialias != 0 || context.compositingOperation != 1)
        return 3;

    [[NSColor colorWithCalibratedRed:1.0 green:0.0 blue:0.0 alpha:0.5]
        drawSwatchInRect:NSMakeRect(0, 0, 8, 8)];
    [NSGraphicsContext setCurrentContext:nil];
    CGContextRelease(raw);
    return pixels[7 * 4] > pixels[7 * 4 + 1] &&
           pixels[7 * 4 + 1] == pixels[7 * 4 + 2] ? 0 : 4;
}
