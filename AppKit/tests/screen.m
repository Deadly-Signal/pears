// SPDX-License-Identifier: MIT
// Cross-link the first single-display NSScreen surface.
#import <AppKit/NSScreen.h>
#import <AppKit/NSColorSpace.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <math.h>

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
    NSScreen *sameNumberScreen = [[NSScreen alloc] init];
    if (![screen isEqual:sameNumberScreen] ||
        screen.hash != sameNumberScreen.hash ||
        [screen isEqual:[NSObject new]])
        return 12;
    if (screen.frame.origin.x != 0.0 || screen.frame.origin.y != 0.0 ||
        screen.frame.size.width <= 0.0 || screen.frame.size.height <= 0.0)
        return 6;
    NSRect frameSnapshot = screen.frame;
    NSRect visibleSnapshot = screen.visibleFrame;
    if (visibleSnapshot.origin.x != frameSnapshot.origin.x ||
        visibleSnapshot.size.width != frameSnapshot.size.width ||
        (visibleSnapshot.size.height != frameSnapshot.size.height &&
         visibleSnapshot.size.height != frameSnapshot.size.height - 30.0) ||
        !NSEqualRects(screen.frame, frameSnapshot))
        return 13;
    NSScreen *unregisteredScreen = [[NSScreen alloc] init];
    if (!NSEqualRects(unregisteredScreen.frame, NSZeroRect) ||
        !NSEqualRects(unregisteredScreen.visibleFrame, NSZeroRect))
        return 14;
    if (screen.colorSpace == nil ||
        screen.colorSpace.colorSpaceModel != NSColorSpaceModelRGB)
        return 3;
    NSDictionary *device = screen.deviceDescription;
    id isScreen = [device objectForKey:@"NSDeviceIsScreen"];
    id bitsPerSample = [device objectForKey:@"NSDeviceBitsPerSample"];
    id deviceSize = [device objectForKey:@"NSDeviceSize"];
    id deviceResolution = [device objectForKey:@"NSDeviceResolution"];
    id deviceColorSpace = [device objectForKey:@"NSColorSpace"];
    id deviceColorSpaceName = [device objectForKey:@"NSColorSpaceName"];
    id deviceScreenNumber = [device objectForKey:@"NSDeviceScreenNumber"];
    if (device == nil || ![isScreen boolValue] ||
        [bitsPerSample integerValue] != 8 ||
        [(NSArray *)deviceSize count] != 2 ||
        [(NSArray *)deviceResolution count] != 2 ||
        deviceColorSpace != screen.colorSpace ||
        ![deviceColorSpaceName isEqual:screen.colorSpace.localizedName] ||
        [deviceScreenNumber integerValue] != screen.screenNumber)
        return 9;
    id displayID = [device objectForKey:@"NSDeviceDisplayID"];
    id displayName = [device objectForKey:@"NSDeviceName"];
    id displayUUID = [device objectForKey:@"NSDeviceUUID"];
    id refreshRate = [device objectForKey:@"NSDeviceRefreshRate"];
    id rotation = [device objectForKey:@"NSDeviceRotation"];
    if ((displayID != nil && [displayID unsignedIntValue] == 0) ||
        (displayName != nil &&
         (![displayName isKindOfClass:[NSString class]] ||
          [(NSString *)displayName length] == 0)) ||
        (displayUUID != nil &&
         ![displayUUID isKindOfClass:[NSString class]]) ||
        (refreshRate != nil && [refreshRate doubleValue] <= 0.0) ||
        (rotation != nil && !isfinite([rotation doubleValue])))
        return 18;
    if ([[(NSArray *)deviceSize objectAtIndex:0] doubleValue] !=
            screen.frame.size.width * screen.backingScaleFactor ||
        [[(NSArray *)deviceResolution objectAtIndex:0] doubleValue] != 72.0)
        return 11;
    if ([[(NSArray *)deviceSize objectAtIndex:1] doubleValue] !=
            screen.frame.size.height * screen.backingScaleFactor ||
        [[(NSArray *)deviceResolution objectAtIndex:1] doubleValue] != 72.0)
        return 15;
    NSDictionary *secondDeviceSnapshot = screen.deviceDescription;
    if (secondDeviceSnapshot == device ||
        ![secondDeviceSnapshot isEqualToDictionary:device] ||
        [device objectForKey:@"NSDeviceSize"] != deviceSize ||
        [device objectForKey:@"NSColorSpace"] != screen.colorSpace)
        return 16;
    if (screen.visibleFrame.size.width != screen.frame.size.width)
        return 4;
    NSRect leftArea = screen.auxiliaryTopLeftArea;
    NSRect rightArea = screen.auxiliaryTopRightArea;
    if ((!NSEqualRects(leftArea, NSZeroRect) &&
         (leftArea.origin.x != frameSnapshot.origin.x ||
          leftArea.origin.y + leftArea.size.height !=
              frameSnapshot.origin.y + frameSnapshot.size.height)) ||
        (!NSEqualRects(rightArea, NSZeroRect) &&
         (rightArea.origin.x + rightArea.size.width !=
              frameSnapshot.origin.x + frameSnapshot.size.width ||
          rightArea.origin.y + rightArea.size.height !=
              frameSnapshot.origin.y + frameSnapshot.size.height)))
        return 17;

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
