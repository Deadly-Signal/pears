// SPDX-License-Identifier: MIT
#import <AppKit/NSScreen.h>
#import <AppKit/NSColorSpace.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#include "window/ws_window_backend.h"
#include <ws_client.h>
#include <objc/runtime.h>

static char NSScreenNumberKey;
static NSMutableDictionary<NSNumber *, NSScreen *> *NSScreenObjectsByNumber;

static BOOL PearsReadScreenFrame(NSInteger screenNumber, NSRect *frame)
{
    if (screenNumber != 0 || frame == NULL)
        return NO;
    ws_conn *connection = pears_ws_shared_connection();
    int width = 0;
    int height = 0;
    if (connection == NULL || ws_conn_screen(connection, &width, &height) != 0 ||
        width <= 0 || height <= 0)
        return NO;
    *frame = NSMakeRect(0.0, 0.0, (double)width, (double)height);
    return YES;
}

@implementation NSScreen

+ (instancetype)mainScreen
{
    return [[self screens] firstObject];
}

+ (NSArray *)screens
{
    NSRect primaryFrame = NSZeroRect;
    if (!PearsReadScreenFrame(0, &primaryFrame))
        return @[];

    @synchronized ([NSScreen class]) {
        if (NSScreenObjectsByNumber == nil)
            NSScreenObjectsByNumber = [[NSMutableDictionary alloc] init];
        NSNumber *number = @0;
        NSScreen *screen = NSScreenObjectsByNumber[number];
        if (screen == nil) {
            screen = [[self alloc] init];
            objc_setAssociatedObject(screen, &NSScreenNumberKey, number,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            NSScreenObjectsByNumber[number] = screen;
        }
        return @[screen];
    }
}

- (NSRect)frame
{
    NSRect frame = NSZeroRect;
    (void)PearsReadScreenFrame(self.screenNumber, &frame);
    return frame;
}

- (NSRect)visibleFrame
{
    // The first desktop surface has no menu-bar or dock reservation yet.
    return self.frame;
}

- (int)depth
{
    // The WindowServer mapped surface is 32-bit BGRA.
    return 32;
}

- (double)backingScaleFactor
{
    // Server coordinates and backing pixels are currently one-to-one.
    return 1.0;
}

- (NSRect)convertRectToBacking:(NSRect)rect
{
    double scale = self.backingScaleFactor;
    rect.origin.x *= scale;
    rect.origin.y *= scale;
    rect.size.width *= scale;
    rect.size.height *= scale;
    return rect;
}

- (NSRect)convertRectFromBacking:(NSRect)rect
{
    double scale = self.backingScaleFactor;
    rect.origin.x /= scale;
    rect.origin.y /= scale;
    rect.size.width /= scale;
    rect.size.height /= scale;
    return rect;
}

- (NSColorSpace *)colorSpace
{
    // pearOS window surfaces are 8-bit BGRA and are interpreted as sRGB.
    return [NSColorSpace sRGBColorSpace];
}

- (NSDictionary *)deviceDescription
{
    NSRect screenFrame = self.frame;
    NSArray *resolution = @[
        @(screenFrame.size.width * self.backingScaleFactor),
        @(screenFrame.size.height * self.backingScaleFactor)
    ];
    return @{
        @"NSDeviceIsScreen": @YES,
        @"NSDeviceBitsPerSample": @8,
        @"NSDeviceSize": resolution,
        @"NSDeviceResolution": @[@72.0, @72.0],
        @"NSColorSpace": self.colorSpace
    };
}

- (NSInteger)screenNumber
{
    return [(NSNumber *)objc_getAssociatedObject(self, &NSScreenNumberKey)
        integerValue];
}

@end
