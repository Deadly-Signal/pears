// SPDX-License-Identifier: MIT
// Cross-link the first single-display NSScreen surface.
#import <AppKit/NSScreen.h>
#import <AppKit/NSColorSpace.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSScreen *screen = [NSScreen mainScreen];
    NSArray *screens = [NSScreen screens];
    if (screen == nil || screens.count != 1 || screens.firstObject != screen)
        return 1;
    NSArray *refreshedScreens = [NSScreen screens];
    if (refreshedScreens.count != screens.count ||
        refreshedScreens.firstObject != screen ||
        [NSScreen mainScreen] != screen)
        return 5;
    if (screen.backingScaleFactor != 1.0 || screen.depth != 32 ||
        screen.screenNumber != 0)
        return 2;
    if (screen.frame.origin.x != 0.0 || screen.frame.origin.y != 0.0 ||
        screen.frame.size.width <= 0.0 || screen.frame.size.height <= 0.0)
        return 6;
    if (screen.colorSpace == nil ||
        screen.colorSpace.colorSpaceModel != NSColorSpaceModelRGB)
        return 3;
    return screen.visibleFrame.size.width == screen.frame.size.width ? 0 : 4;
}
