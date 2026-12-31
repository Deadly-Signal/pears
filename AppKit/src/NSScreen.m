// SPDX-License-Identifier: MIT
#import <AppKit/NSScreen.h>
#import <AppKit/NSColorSpace.h>
#import <AppKit/NSDesktopConstants.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSNotification.h>
#import <dispatch/dispatch.h>
#import <math.h>
#include <dlfcn.h>
#include "window/ws_window_backend.h"
#include <ws_client.h>
#include <objc/runtime.h>

static char NSScreenNumberKey;
static NSMutableDictionary<NSNumber *, NSScreen *> *NSScreenObjectsByNumber;
static NSMutableArray<NSScreen *> *NSScreenOrdering;
static uint32_t NSScreenDisplayIDs[64];
static uint32_t NSScreenDisplayCount;
static BOOL NSScreenCallbackRegistered;
static BOOL NSScreenRefreshInProgress;
static BOOL NSScreenHasSnapshot;
static BOOL NSScreenGeometryChanged;
typedef uint32_t (*PearsGetDisplaysFunction)(uint32_t, uint32_t *, uint32_t *);
typedef uint32_t (*PearsMainDisplayFunction)(void);
typedef CGRect (*PearsDisplayBoundsFunction)(uint32_t);
typedef size_t (*PearsDisplayPixelsFunction)(uint32_t);
typedef uint32_t (*PearsRegisterDisplayCallbackFunction)(void (*)(uint32_t,
    uint32_t, void *), void *);

static void *PearsCoreGraphicsSymbol(const char *name)
{
    return dlsym(RTLD_DEFAULT, name);
}

static PearsDisplayBoundsFunction PearsBoundsFunction(void)
{
    return (PearsDisplayBoundsFunction)PearsCoreGraphicsSymbol("CGDisplayBounds");
}

static NSRect PearsMenuBarArea(NSRect frame, double width, BOOL right)
{
    if (frame.size.width <= 0.0 || frame.size.height <= 0.0)
        return NSZeroRect;
    double height = fmin(30.0, frame.size.height);
    width = fmin(width, frame.size.width);
    double x = right ? NSMaxX(frame) - width : frame.origin.x;
    return NSMakeRect(x, NSMaxY(frame) - height, width, height);
}

static NSRect PearsFrameForDisplay(uint32_t displayID)
{
    PearsDisplayBoundsFunction boundsFunction = PearsBoundsFunction();
    PearsMainDisplayFunction mainDisplayFunction =
        (PearsMainDisplayFunction)PearsCoreGraphicsSymbol("CGMainDisplayID");
    if (boundsFunction == NULL || mainDisplayFunction == NULL)
        return NSZeroRect;
    CGRect bounds = boundsFunction(displayID);
    CGRect mainBounds = boundsFunction(mainDisplayFunction());
    return NSMakeRect(bounds.origin.x,
        CGRectGetMaxY(mainBounds) - CGRectGetMaxY(bounds),
        bounds.size.width, bounds.size.height);
}

static BOOL PearsDisplayIDForScreen(NSInteger screenNumber, uint32_t *displayID)
{
    if (displayID == NULL || screenNumber < 0)
        return NO;
    @synchronized ([NSScreen class]) {
        if ((NSUInteger)screenNumber >= NSScreenDisplayCount)
            return NO;
        *displayID = NSScreenDisplayIDs[screenNumber];
        return YES;
    }
}

static void PearsDisplayChanged(uint32_t displayID,
    uint32_t flags, void *context)
{
    (void)displayID;
    (void)flags;
    (void)context;
    @synchronized ([NSScreen class]) {
        NSScreenGeometryChanged = YES;
    }
}

static BOOL PearsReadScreenFrame(NSInteger screenNumber, NSRect *frame)
{
    if (frame == NULL)
        return NO;
    *frame = NSZeroRect;
    if (screenNumber < 0)
        return NO;
    if ((NSUInteger)screenNumber < NSScreenDisplayCount) {
        *frame = PearsFrameForDisplay(NSScreenDisplayIDs[screenNumber]);
        return frame->size.width > 0 && frame->size.height > 0;
    }
    if (screenNumber != 0)
        return NO;
    ws_conn *connection = pears_ws_shared_connection();
    int width = 0, height = 0;
    if (connection == NULL || ws_conn_screen(connection, &width, &height) != 0 ||
        width <= 0 || height <= 0)
        return NO;
    *frame = NSMakeRect(0, 0, width, height);
    return YES;
}

static void PearsRefreshScreens(Class screenClass)
{
    uint32_t count = 0;
    uint32_t ids[64];
    PearsGetDisplaysFunction getDisplays =
        (PearsGetDisplaysFunction)PearsCoreGraphicsSymbol("CGGetActiveDisplayList");
    PearsMainDisplayFunction mainDisplayFunction =
        (PearsMainDisplayFunction)PearsCoreGraphicsSymbol("CGMainDisplayID");
    if (getDisplays == NULL || mainDisplayFunction == NULL ||
        getDisplays(64, ids, &count) != 0 || count == 0)
        count = 0;
    if (count > 64)
        count = 64;
    uint32_t mainID = mainDisplayFunction != NULL ? mainDisplayFunction() : 0;
    for (uint32_t i = 0; i < count; i++) {
        if (ids[i] == mainID) {
            uint32_t value = ids[0]; ids[0] = ids[i]; ids[i] = value;
            break;
        }
    }
    if (count == 0) {
        NSRect fallback;
        if (PearsReadScreenFrame(0, &fallback))
            ids[count++] = 0;
    }
    @synchronized ([NSScreen class]) {
        if (NSScreenRefreshInProgress)
            return;
        NSScreenRefreshInProgress = YES;
    }
    BOOL changed = NO;
    @synchronized ([NSScreen class]) {
        if (NSScreenObjectsByNumber == nil)
            NSScreenObjectsByNumber = [[NSMutableDictionary alloc] init];
        if (NSScreenOrdering == nil)
            NSScreenOrdering = [[NSMutableArray alloc] init];
        if (NSScreenDisplayCount != count)
            changed = YES;
        for (uint32_t i = 0; !changed && i < count; i++)
            changed = NSScreenDisplayIDs[i] != ids[i];
        if (changed || !NSScreenHasSnapshot)
            [NSScreenOrdering removeAllObjects];
        NSScreenDisplayCount = count;
        for (uint32_t i = 0; i < count; i++) {
            NSScreenDisplayIDs[i] = ids[i];
            NSNumber *number = @(i);
            NSScreen *screen = NSScreenObjectsByNumber[number];
            if (screen == nil) {
                screen = [[screenClass alloc] init];
                objc_setAssociatedObject(screen, &NSScreenNumberKey, number,
                    OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                NSScreenObjectsByNumber[number] = screen;
            }
            if (changed || !NSScreenHasSnapshot)
                [NSScreenOrdering addObject:screen];
        }
        PearsRegisterDisplayCallbackFunction registerCallback =
            (PearsRegisterDisplayCallbackFunction)PearsCoreGraphicsSymbol(
                "CGDisplayRegisterReconfigurationCallback");
        if (!NSScreenCallbackRegistered && registerCallback != NULL &&
            registerCallback(PearsDisplayChanged, NULL) == 0)
            NSScreenCallbackRegistered = YES;
        changed = changed || NSScreenGeometryChanged;
        NSScreenGeometryChanged = NO;
        NSScreenHasSnapshot = YES;
        NSScreenRefreshInProgress = NO;
    }
    if (changed) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[NSNotificationCenter defaultCenter]
                postNotificationName:
                    NSApplicationDidChangeScreenParametersNotification
                              object:nil];
        });
    }
}

@implementation NSScreen

+ (instancetype)mainScreen
{
    return [[self screens] firstObject];
}

+ (instancetype)deepestScreen
{
    return [[self screens] lastObject];
}

+ (NSArray *)screens
{
    PearsRefreshScreens(self);
    @synchronized ([NSScreen class]) {
        return [NSScreenOrdering copy];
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
    NSRect frame = self.frame;
    if (frame.size.width <= 0.0 || frame.size.height <= 0.0)
        return NSZeroRect;

    /*
     * Query the screen-reservation API when a host provides one. Its return
     * value is a screen-space rectangle and therefore needs no local offset.
     */
    uint32_t displayID = 0;
    uint32_t displayCount = 0;
    @synchronized ([NSScreen class]) {
        displayCount = NSScreenDisplayCount;
        if (self.screenNumber >= 0 &&
            (NSUInteger)self.screenNumber < displayCount)
            displayID = NSScreenDisplayIDs[self.screenNumber];
    }
    typedef CGRect (*PearsVisibleFrameFunction)(uint32_t);
    PearsVisibleFrameFunction visibleFunction =
        (PearsVisibleFrameFunction)PearsCoreGraphicsSymbol("CGDisplayVisibleBounds");
    if (visibleFunction != NULL &&
        (NSUInteger)self.screenNumber < displayCount) {
        CGRect visible = visibleFunction(displayID);
        CGRect displayBounds = PearsBoundsFunction() != NULL ?
            PearsBoundsFunction()(displayID) : CGRectZero;
        if (visible.size.width > 0.0 && visible.size.height > 0.0 &&
            displayBounds.size.height > 0.0)
            return NSMakeRect(visible.origin.x,
                frame.origin.y + CGRectGetMaxY(displayBounds) -
                    CGRectGetMaxY(visible),
                visible.size.width, visible.size.height);
    }
    PearsMainDisplayFunction mainDisplayFunction =
        (PearsMainDisplayFunction)PearsCoreGraphicsSymbol("CGMainDisplayID");
    if (displayCount > 0 && mainDisplayFunction != NULL &&
        displayID != mainDisplayFunction())
        return frame;
    double menuBarHeight = fmin(30.0, frame.size.height);
    if (menuBarHeight <= 0.0)
        return frame;
    frame.size.height -= menuBarHeight;
    return frame;
}

- (NSRect)convertRectToScreen:(NSRect)rect
{
    NSRect frame = self.frame;
    rect.origin.x += frame.origin.x;
    rect.origin.y += frame.origin.y;
    return rect;
}

- (NSRect)convertRectFromScreen:(NSRect)rect
{
    NSRect frame = self.frame;
    rect.origin.x -= frame.origin.x;
    rect.origin.y -= frame.origin.y;
    return rect;
}

- (NSRect)auxiliaryTopLeftArea
{
    uint32_t displayID = 0;
    PearsMainDisplayFunction mainDisplayFunction =
        (PearsMainDisplayFunction)PearsCoreGraphicsSymbol("CGMainDisplayID");
    if (!PearsDisplayIDForScreen(self.screenNumber, &displayID) ||
        mainDisplayFunction == NULL || displayID != mainDisplayFunction())
        return NSZeroRect;
    return PearsMenuBarArea(self.frame, 44.0, NO);
}

- (NSRect)auxiliaryTopRightArea
{
    uint32_t displayID = 0;
    PearsMainDisplayFunction mainDisplayFunction =
        (PearsMainDisplayFunction)PearsCoreGraphicsSymbol("CGMainDisplayID");
    if (!PearsDisplayIDForScreen(self.screenNumber, &displayID) ||
        mainDisplayFunction == NULL || displayID != mainDisplayFunction())
        return NSZeroRect;
    return PearsMenuBarArea(self.frame, 120.0, YES);
}

- (int)depth
{
    // The WindowServer mapped surface is 32-bit BGRA.
    return 32;
}

- (double)backingScaleFactor
{
    uint32_t displayID = 0;
    if (!PearsDisplayIDForScreen(self.screenNumber, &displayID))
        return 1.0;
    PearsDisplayBoundsFunction boundsFunction = PearsBoundsFunction();
    PearsDisplayPixelsFunction pixelsFunction =
        (PearsDisplayPixelsFunction)PearsCoreGraphicsSymbol("CGDisplayPixelsWide");
    if (boundsFunction == NULL || pixelsFunction == NULL)
        return 1.0;
    NSRect bounds = boundsFunction(displayID);
    size_t pixels = pixelsFunction(displayID);
    return bounds.size.width > 0 && pixels > 0 ?
        (double)pixels / bounds.size.width : 1.0;
}

- (NSRect)convertRectToBacking:(NSRect)rect
{
    double scale = self.backingScaleFactor;
    if (!isfinite(scale) || scale <= 0.0 ||
        !isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height))
        return rect;
    rect.origin.x *= scale;
    rect.origin.y *= scale;
    rect.size.width *= scale;
    rect.size.height *= scale;
    return rect;
}

- (NSRect)convertRectFromBacking:(NSRect)rect
{
    double scale = self.backingScaleFactor;
    if (!isfinite(scale) || scale <= 0.0 ||
        !isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height))
        return rect;
    rect.origin.x /= scale;
    rect.origin.y /= scale;
    rect.size.width /= scale;
    rect.size.height /= scale;
    return rect;
}

- (NSRect)backingAlignedRect:(NSRect)rect options:(NSUInteger)options
{
    double scale = self.backingScaleFactor;
    if (!isfinite(scale) || scale <= 0.0 ||
        !isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height))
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
    NSMutableDictionary *description = [@{
        @"NSDeviceIsScreen": @YES,
        @"NSDeviceBitsPerSample": @8,
        @"NSDeviceSize": pixelCounts,
        @"NSDeviceResolution": @[@72.0, @72.0],
        @"NSDeviceScreenNumber": number,
        @"NSColorSpace": screenColorSpace,
        @"NSColorSpaceName": colorSpaceName
    } mutableCopy];
    uint32_t displayID = 0;
    if (PearsDisplayIDForScreen(self.screenNumber, &displayID))
        description[@"NSDeviceDisplayID"] = @(displayID);
    // TODO: Resolve localized display names and UUIDs when WindowServer/
    // CoreGraphics exposes a stable cross-platform name/UUID query.
    return description;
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
