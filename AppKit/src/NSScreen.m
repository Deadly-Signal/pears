// SPDX-License-Identifier: MIT
#import <AppKit/NSScreen.h>
#import <AppKit/NSColorSpace.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <math.h>
#include "window/ws_window_backend.h"
#include <ws_client.h>
#include <objc/runtime.h>

static char NSScreenNumberKey;
static NSMutableDictionary<NSNumber *, NSScreen *> *NSScreenObjectsByNumber;

static BOOL PearsReadScreenFrame(NSInteger screenNumber, NSRect *frame)
{
    if (frame == NULL)
        return NO;
    *frame = NSZeroRect;
    if (screenNumber < 0 || screenNumber != 0)
        return NO;

    ws_conn *connection = pears_ws_shared_connection();
    int width = 0;
    int height = 0;
    if (connection == NULL ||
        ws_conn_screen(connection, &width, &height) != 0 ||
        width <= 0 || height <= 0)
        return NO;

    /* Keep one coherent server snapshot and never expose partial dimensions. */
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
    NSRect frame = NSZeroRect;
    (void)PearsReadScreenFrame(self.screenNumber, &frame);
    /*
     * TODO: WindowServer currently exposes no reservation/layout query for
     * menu bar, Dock, or safe-area insets; retain a safe full-frame fallback.
     */
    return frame;
}

- (NSRect)convertRectToScreen:(NSRect)rect
{
    return rect;
}

- (NSRect)convertRectFromScreen:(NSRect)rect
{
    return rect;
}

- (NSRect)auxiliaryTopLeftArea
{
    // TODO: WindowServer does not expose the active menu-bar's left exclusion.
    return NSZeroRect;
}

- (NSRect)auxiliaryTopRightArea
{
    // TODO: WindowServer does not expose status-item/notch exclusion geometry.
    return NSZeroRect;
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

- (NSRect)backingAlignedRect:(NSRect)rect options:(NSUInteger)options
{
    double scale = self.backingScaleFactor;
    if (!isfinite(scale) || scale <= 0.0)
        return rect;

    double minX = rect.origin.x * scale;
    double minY = rect.origin.y * scale;
    double maxX = (rect.origin.x + rect.size.width) * scale;
    double maxY = (rect.origin.y + rect.size.height) * scale;
    /* NSAlignmentOptions uses paired min/max bits for each axis:
       inward rounds min up/max down; outward rounds min down/max up. */
    const NSUInteger minXInward = 1UL << 0;
    const NSUInteger minYInward = 1UL << 1;
    const NSUInteger maxXInward = 1UL << 2;
    const NSUInteger maxYInward = 1UL << 3;
    const NSUInteger minXOutward = 1UL << 4;
    const NSUInteger minYOutward = 1UL << 5;
    const NSUInteger maxXOutward = 1UL << 6;
    const NSUInteger maxYOutward = 1UL << 7;
    minX = options & minXInward ? ceil(minX) :
        (options & minXOutward ? floor(minX) : nearbyint(minX));
    minY = options & minYInward ? ceil(minY) :
        (options & minYOutward ? floor(minY) : nearbyint(minY));
    maxX = options & maxXInward ? floor(maxX) :
        (options & maxXOutward ? ceil(maxX) : nearbyint(maxX));
    maxY = options & maxYInward ? floor(maxY) :
        (options & maxYOutward ? ceil(maxY) : nearbyint(maxY));
    return NSMakeRect(minX / scale, minY / scale,
                      (maxX - minX) / scale, (maxY - minY) / scale);
}

- (NSColorSpace *)colorSpace
{
    // pearOS window surfaces are 8-bit BGRA and are interpreted as sRGB.
    return [NSColorSpace sRGBColorSpace];
}

- (NSDictionary *)deviceDescription
{
    /*
     * Build the dictionary from one geometry sample. NSScreen values can
     * change when the WindowServer changes display configuration; querying
     * frame twice could otherwise publish mismatched size and resolution.
     */
    NSRect screenFrame = self.frame;
    double scale = self.backingScaleFactor;
    NSArray *pixelCounts = @[
        @(screenFrame.size.width * scale),
        @(screenFrame.size.height * scale)
    ];
    NSColorSpace *screenColorSpace = self.colorSpace;
    NSString *colorSpaceName = screenColorSpace.localizedName ?: @"sRGB";
    NSNumber *number = @(self.screenNumber);
    return @{
        @"NSDeviceIsScreen": @YES,
        @"NSDeviceBitsPerSample": @8,
        @"NSDeviceSize": pixelCounts,
        @"NSDeviceResolution": @[@72.0, @72.0],
        @"NSDeviceScreenNumber": number,
        @"NSColorSpace": screenColorSpace,
        @"NSColorSpaceName": colorSpaceName
    };
}

- (NSInteger)screenNumber
{
    return [(NSNumber *)objc_getAssociatedObject(self, &NSScreenNumberKey)
        integerValue];
}

- (NSUInteger)hash
{
    return [@((long long)self.screenNumber) hash];
}

- (BOOL)isEqual:(id)object
{
    if (self == object)
        return YES;
    if (![object isKindOfClass:[NSScreen class]])
        return NO;
    return self.screenNumber == [(NSScreen *)object screenNumber];
}

@end
