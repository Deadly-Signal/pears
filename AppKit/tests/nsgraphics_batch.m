// SPDX-License-Identifier: MIT
// Exercise batched drawing helpers with and without an active CGContext.
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>

int main(void)
{
    NSGraphicsContext *context = [[NSGraphicsContext alloc] initWithCGContext:NULL];
    [NSGraphicsContext setCurrentContext:context];
    context.compositingOperation = NSCompositeCopy;
    context.patternPhase = CGPointMake(2.0, 3.0);
    NSRect rects[] = {
        NSMakeRect(0.0, 0.0, 8.0, 6.0),
        NSMakeRect(10.0, 4.0, 5.0, 9.0)
    };
    NSRectFillList(rects, 2);
    NSRectFillList(NULL, 0);
    NSFrameRectWithWidth(rects[0], 2.0);
    NSDrawRoundedRect(rects[0], 2.0, NSCompositeSourceOver);
    NSDrawFocusRing(rects[1]);
    NSDrawImage(rects[0], NULL, NSCompositeCopy, 1.0);
    NSRectClipList(rects, 2);
    [NSGraphicsContext setCurrentContext:nil];
    NSRectFillList(rects, 2);
    NSFrameRectWithWidth(rects[0], 1.0);
    NSDrawRoundedRect(rects[0], 3.0, NSCompositeCopy);
    NSDrawFocusRing(rects[0]);
    return 0;
}
