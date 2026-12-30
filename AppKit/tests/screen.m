// SPDX-License-Identifier: MIT
// Cross-link the first single-display NSScreen surface.
#import <AppKit/NSScreen.h>
#import <AppKit/NSColorSpace.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>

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
    NSDictionary *device = screen.deviceDescription;
    id isScreen = [device objectForKey:@"NSDeviceIsScreen"];
    id bitsPerSample = [device objectForKey:@"NSDeviceBitsPerSample"];
    id deviceSize = [device objectForKey:@"NSDeviceSize"];
    id deviceResolution = [device objectForKey:@"NSDeviceResolution"];
    id deviceColorSpace = [device objectForKey:@"NSColorSpace"];
    if (device == nil || ![isScreen boolValue] ||
        [bitsPerSample integerValue] != 8 ||
        [(NSArray *)deviceSize count] != 2 ||
        [(NSArray *)deviceResolution count] != 2 ||
        deviceColorSpace != screen.colorSpace)
        return 9;
    if (screen.visibleFrame.size.width != screen.frame.size.width)
        return 4;

    NSRect logical = NSMakeRect(3.0, 5.0, 11.0, 13.0);
    NSScreen *scaledScreen = [[ScaledTestScreen alloc] init];
    NSRect backing = [scaledScreen convertRectToBacking:logical];
    if (backing.origin.x != 6.0 || backing.origin.y != 10.0 ||
        backing.size.width != 22.0 || backing.size.height != 26.0)
        return 7;
    NSRect roundTrip = [scaledScreen convertRectFromBacking:backing];
    if (!NSEqualRects(roundTrip, logical))
        return 8;

    NSRect fractional = NSMakeRect(1.1, 2.1, 3.2, 4.2);
    NSRect aligned = [scaledScreen backingAlignedRect:fractional
        options:(1UL << 4) | (1UL << 5) | (1UL << 6) | (1UL << 7)];
    return NSEqualRects(aligned, NSMakeRect(1.0, 2.0, 3.5, 4.5)) ? 0 : 10;
}
