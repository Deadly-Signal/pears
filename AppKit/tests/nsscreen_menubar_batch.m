// SPDX-License-Identifier: MIT
// Exercise menu-bar exclusions, visible geometry, and screen coordinates.
#import <AppKit/NSScreen.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSScreen *screen = [NSScreen mainScreen];
    if (screen == nil)
        return 1;

    NSRect frame = screen.frame;
    NSRect visible = screen.visibleFrame;
    if (frame.size.width <= 0.0 || frame.size.height <= 30.0 ||
        visible.origin.x != frame.origin.x ||
        visible.origin.y != frame.origin.y ||
        visible.size.width != frame.size.width ||
        visible.size.height != frame.size.height - 30.0)
        return 2;

    NSRect left = screen.auxiliaryTopLeftArea;
    NSRect right = screen.auxiliaryTopRightArea;
    if (left.origin.x != frame.origin.x ||
        left.origin.y != frame.origin.y + frame.size.height - 30.0 ||
        left.size.width != 44.0 || left.size.height != 30.0 ||
        right.origin.x != frame.origin.x + frame.size.width - 120.0 ||
        right.origin.y != left.origin.y ||
        right.size.width != 120.0 || right.size.height != 30.0)
        return 3;

    NSRect local = NSMakeRect(8.0, 12.0, 40.0, 20.0);
    NSRect global = [screen convertRectToScreen:local];
    if (!NSEqualRects([screen convertRectFromScreen:global], local))
        return 4;

    NSArray *screens = [NSScreen screens];
    return screens.count > 0 && screens.firstObject == screen ? 0 : 5;
}
