// SPDX-License-Identifier: MIT
// Exercise NSScreen geometry snapshots and unavailable-region fallbacks.
#import <AppKit/NSScreen.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSScreen *screen = [NSScreen mainScreen];
    if (screen == nil || [NSScreen screens].firstObject != screen)
        return 1;

    NSRect frame = screen.frame;
    NSRect visible = screen.visibleFrame;
    if (frame.size.width <= 0.0 || frame.size.height <= 0.0 ||
        visible.origin.x != frame.origin.x ||
        visible.size.width != frame.size.width ||
        (visible.size.height != frame.size.height &&
         visible.size.height != frame.size.height - 30.0))
        return 2;

    NSRect left = screen.auxiliaryTopLeftArea;
    NSRect right = screen.auxiliaryTopRightArea;
    if ((!NSEqualRects(left, NSZeroRect) &&
         (left.origin.x != frame.origin.x ||
          left.origin.y + left.size.height != frame.origin.y + frame.size.height)) ||
        (!NSEqualRects(right, NSZeroRect) &&
         (right.origin.x + right.size.width != frame.origin.x + frame.size.width ||
          right.origin.y + right.size.height != frame.origin.y + frame.size.height)))
        return 3;

    NSRect input = NSMakeRect(12.5, 24.0, 300.0, 180.0);
    NSRect backing = [screen convertRectToBacking:input];
    if (!NSEqualRects(backing, input) ||
        !NSEqualRects([screen convertRectFromBacking:backing], input))
        return 4;

    /* Geometry is queried on demand, while object identity remains stable. */
    if ([NSScreen mainScreen] != screen ||
        !NSEqualRects(screen.frame, frame))
        return 5;
    return 0;
}
