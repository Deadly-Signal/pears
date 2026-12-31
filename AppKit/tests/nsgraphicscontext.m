// SPDX-License-Identifier: MIT
// Focused fixture for per-context rendering options and saved-state nesting.
#import <AppKit/NSGraphicsContext.h>
#include <math.h>

int main(void)
{
    CGContextRef rawContext = (CGContextRef)(void *)0x1234;
    NSGraphicsContext *factoryContext =
        [NSGraphicsContext graphicsContextWithCGContext:rawContext flipped:1];
    if (factoryContext == nil || factoryContext.CGContext != rawContext ||
        !factoryContext.isFlipped ||
        [NSGraphicsContext graphicsContextWithCGContext:NULL flipped:0] != nil)
        return 7;

    NSGraphicsContext *context = [[NSGraphicsContext alloc] initWithCGContext:NULL];
    // Restoring an empty stack is a no-op and must not manufacture state.
    [context restoreGraphicsState];
    if (context.shouldAntialias != 1 || context.imageInterpolation != 0)
        return 8;
    context.patternPhase = CGPointMake(INFINITY, 1.0);
    if (context.patternPhase.x != 0.0 || context.patternPhase.y != 0.0)
        return 11;
    CGPoint phase = {2.5, -3.0};
    context.shouldAntialias = 1;
    context.imageInterpolation = 3;
    context.patternPhase = phase;
    context.compositingOperation = 7;
    context.colorRenderingIntent = 2;
    context.flipped = 1;

    if (context.shouldAntialias != 1 || context.imageInterpolation != 3 ||
        context.patternPhase.x != 2.5 || context.patternPhase.y != -3.0 ||
        context.compositingOperation != 7 || context.colorRenderingIntent != 2 ||
        !context.isFlipped)
        return 1;

    // Pattern phase is a context-local rendering option and must survive a
    // nested graphics-state save/restore without leaking the inner phase.
    [context saveGraphicsState];
    context.patternPhase = CGPointMake(20.0, 21.0);
    [context restoreGraphicsState];
    if (context.patternPhase.x != 2.5 || context.patternPhase.y != -3.0)
        return 10;

    [NSGraphicsContext setCurrentContext:context];
    NSGraphicsContext *outerContext = [[NSGraphicsContext alloc] initWithCGContext:NULL];
    [NSGraphicsContext _pushGraphicsContext:outerContext];
    if ([NSGraphicsContext currentContext] != outerContext ||
        [NSGraphicsContext _popGraphicsContext] != context ||
        [NSGraphicsContext currentContext] != context)
        return 5;
    [NSGraphicsContext _pushGraphicsContext:nil];
    if ([NSGraphicsContext currentContext] != nil ||
        [NSGraphicsContext _popGraphicsContext] != context)
        return 6;
    [NSGraphicsContext saveGraphicsState];
    context.shouldAntialias = 0;
    context.imageInterpolation = 1;
    context.patternPhase = CGPointMake(0.0, 0.0);
    context.compositingOperation = 4;
    context.colorRenderingIntent = 1;
    context.flipped = 0;
    [context saveGraphicsState];
    context.patternPhase = CGPointMake(8.0, 9.0);
    [context restoreGraphicsState];
    if (context.patternPhase.x != 0.0 || context.patternPhase.y != 0.0)
        return 2;
    // A restore with no matching save is also a no-op.
    [context restoreGraphicsState];
    if (context.patternPhase.x != 0.0 || context.patternPhase.y != 0.0)
        return 9;
    [NSGraphicsContext restoreGraphicsState];
    if ([NSGraphicsContext currentContext] != context || !context.isFlipped ||
        context.shouldAntialias != 1 ||
        context.imageInterpolation != 3 || context.patternPhase.x != 2.5 ||
        context.patternPhase.y != -3.0 || context.compositingOperation != 7 ||
        context.colorRenderingIntent != 2)
        return 3;

    [NSGraphicsContext setCurrentContext:nil];
    if ([NSGraphicsContext currentContext] != nil)
        return 4;
    [context flushGraphics];
    return 0;
}
