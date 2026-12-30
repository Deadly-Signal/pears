// SPDX-License-Identifier: MIT
// Cross-link the first single-display NSScreen surface.
#import <AppKit/NSScreen.h>
#import <AppKit/NSColorSpace.h>
#import <Foundation/NSArray.h>

@interface ScaledTestScreen : NSScreen
@end

@implementation ScaledTestScreen
- (double)backingScaleFactor { return 2.0; }
@end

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
    if (screen.visibleFrame.size.width != screen.frame.size.width)
        return 4;

    NSRect logical = NSMakeRect(3.0, 5.0, 11.0, 13.0);
    NSScreen *scaledScreen = [[ScaledTestScreen alloc] init];
    NSRect backing = [scaledScreen convertRectToBacking:logical];
    if (backing.origin.x != 6.0 || backing.origin.y != 10.0 ||
        backing.size.width != 22.0 || backing.size.height != 26.0)
        return 7;
    NSRect roundTrip = [scaledScreen convertRectFromBacking:backing];
    return NSEqualRects(roundTrip, logical) ? 0 : 8;
}
