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
        !NSEqualRects(frame, visible))
        return 2;

    /*
     * pearOS currently has no WindowServer layout query for menu-bar
     * exclusions, so both auxiliary regions must remain empty.
     */
    if (!NSEqualRects(screen.auxiliaryTopLeftArea, NSZeroRect) ||
        !NSEqualRects(screen.auxiliaryTopRightArea, NSZeroRect))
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
