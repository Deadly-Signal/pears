// SPDX-License-Identifier: MIT
// Cross-link the first single-display NSScreen surface.
#import <AppKit/NSScreen.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSScreen *screen = [NSScreen mainScreen];
    NSArray *screens = [NSScreen screens];
    if (screen == nil || screens.count != 1 || screens.firstObject != screen)
        return 1;
    if (screen.backingScaleFactor != 1.0 || screen.depth != 32 ||
        screen.screenNumber != 0)
        return 2;
    return screen.visibleFrame.size.width == screen.frame.size.width ? 0 : 3;
}
