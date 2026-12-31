// SPDX-License-Identifier: MIT
// Exercise the expanded graphics helper API's argument guards and context stack.
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>

int main(void)
{
    NSGraphicsContext *context = [[NSGraphicsContext alloc] initWithCGContext:NULL];
    [NSGraphicsContext _pushGraphicsContext:context];
    if (NSGraphicsContext.currentContext != context)
        return 1;

    NSRect rect = NSMakeRect(2.0, 3.0, 40.0, 30.0);
    NSRectClipRounded(rect, 8.0);
    NSFrameRoundedRect(rect, 8.0, 2.0, NSCompositeCopy);
    NSDrawRoundedRect(rect, 100.0, NSCompositeSourceOver);
    NSDrawFocusRingWithWidth(rect, 4.0, 0.8);
    NSDrawFocusRingWithWidth(rect, -1.0, 1.0);
    NSDrawNinePartImage(rect, NULL, 4.0, 4.0, 4.0, 4.0,
                        NSCompositeSourceOver, 1.0);
    NSRect disjoint[] = { NSMakeRect(0.0, 0.0, 5.0, 5.0),
                          NSMakeRect(10.0, 10.0, 5.0, 5.0) };
    NSRectClipList(disjoint, 2);

    if ([NSGraphicsContext _popGraphicsContext] != context ||
        NSGraphicsContext.currentContext != nil)
        return 2;
    [NSGraphicsContext _popGraphicsContext];
    return 0;
}
