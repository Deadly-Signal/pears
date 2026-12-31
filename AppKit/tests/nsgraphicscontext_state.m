// SPDX-License-Identifier: MIT
// Exercise nested context state and the geometry/clip helper entry points.
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSAffineTransform.h>
#include <math.h>

int main(void)
{
    NSGraphicsContext *context = [[NSGraphicsContext alloc] initWithCGContext:NULL];
    [NSGraphicsContext setCurrentContext:context];
    if (context.compositingOperation != NSCompositeSourceOver)
        return 5;
    context.shouldAntialias = 0;
    context.imageInterpolation = 2;
    context.patternPhase = CGPointMake(3.0, -4.0);
    context.compositingOperation = NSCompositeCopy;
    context.colorRenderingIntent = 1;
    context.flipped = 1;

    [context saveGraphicsState];
    context.shouldAntialias = 1;
    context.imageInterpolation = 3;
    context.patternPhase = CGPointMake(8.0, 9.0);
    context.compositingOperation = NSCompositeXOR;
    context.colorRenderingIntent = 2;
    context.flipped = 0;
    [context saveGraphicsState];
    context.patternPhase = CGPointMake(1.0, 2.0);
    [context restoreGraphicsState];
    if (context.patternPhase.x != 8.0 || context.patternPhase.y != 9.0)
        return 1;
    [context restoreGraphicsState];
    if (context.shouldAntialias != 0 || context.imageInterpolation != 2 ||
        context.patternPhase.x != 3.0 || context.patternPhase.y != -4.0 ||
        context.compositingOperation != NSCompositeCopy ||
        context.colorRenderingIntent != 1 || !context.isFlipped)
        return 2;

    NSRect rect = NSMakeRect(10.0, 20.0, 30.0, 40.0);
    if (!NSPointInRect(NSMakePoint(10.0, 20.0), rect) ||
        NSPointInRect(NSMakePoint(40.0, 60.0), rect))
        return 3;
    NSRect slice = NSZeroRect;
    NSRect remainder = NSZeroRect;
    NSDivideRect(rect, &slice, &remainder, 5.0, NSMinXEdge);
    if (slice.size.width != 5.0 || remainder.origin.x != 15.0)
        return 4;

    NSRectFill(NSZeroRect);
    NSRectFillUsingOperation(NSZeroRect, NSCompositeCopy);
    NSRectClip(NSZeroRect);
    NSRect clips[] = { NSZeroRect, rect };
    NSRectClipList(clips, 2);
    NSRect invalid = NSMakeRect(INFINITY, 0.0, 1.0, 1.0);
    NSDrawRoundedRect(invalid, 2.0, NSCompositeCopy);
    NSFrameRoundedRect(invalid, 2.0, 1.0, NSCompositeCopy);
    NSRectClip(invalid);
    NSRect invalidClips[] = { invalid, rect };
    NSRectClipList(invalidClips, 2);

    NSAffineTransform *quarterTurn =
        [NSAffineTransform transformWithCGAffineTransform:
            CGAffineTransformMake(0.0, 1.0, -1.0, 0.0, 4.0, 5.0)];
    if (!quarterTurn.isRectilinear)
        return 5;
    NSAffineTransform *smallScale =
        [NSAffineTransform transformWithCGAffineTransform:
            CGAffineTransformMake(1e-12, 0.0, 0.0, 1e-12, 0.0, 0.0)];
    NSPoint recovered = [smallScale inverseTransformPoint:NSMakePoint(2e-12, 3e-12)];
    if (smallScale.isSingular || fabs(recovered.x - 2.0) > 1e-9 ||
        fabs(recovered.y - 3.0) > 1e-9)
        return 6;

    [NSGraphicsContext setCurrentContext:nil];
    return 0;
}
