// SPDX-License-Identifier: MIT
#import <AppKit/NSScreen.h>
#import <AppKit/NSColorSpace.h>
#import <AppKit/NSDesktopConstants.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSData.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSNotification.h>
#import <CoreFoundation/CoreFoundation.h>
#import <dispatch/dispatch.h>
#include <limits.h>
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
static void PearsRefreshScreens(Class screenClass);
typedef uint32_t (*PearsGetDisplaysFunction)(uint32_t, uint32_t *, uint32_t *);
typedef uint32_t (*PearsMainDisplayFunction)(void);
typedef CGRect (*PearsDisplayBoundsFunction)(uint32_t);
typedef size_t (*PearsDisplayPixelsFunction)(uint32_t);
typedef size_t (*PearsDisplayDepthFunction)(uint32_t);
typedef CFStringRef (*PearsDisplayNameFunction)(uint32_t);
typedef CFUUIDRef (*PearsDisplayUUIDFunction)(uint32_t);
typedef double (*PearsDisplayRotationFunction)(uint32_t);
typedef void *(*PearsCopyDisplayModeFunction)(uint32_t);
typedef double (*PearsModeRefreshRateFunction)(void *);
typedef void (*PearsReleaseDisplayModeFunction)(void *);
typedef CFArrayRef (*PearsCopyDisplayModesFunction)(uint32_t, CFDictionaryRef);
typedef size_t (*PearsModePixelsFunction)(void *);
typedef uint32_t (*PearsDisplayServiceFunction)(uint32_t);
typedef CFDictionaryRef (*PearsCopyDisplayInfoFunction)(uint32_t, uint32_t);
typedef CFTypeRef (*PearsRegistryPropertyFunction)(uint32_t, CFStringRef,
    CFAllocatorRef, uint32_t);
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

static NSColorSpace *PearsColorSpaceFromColorSyncRepository(uint32_t displayID)
{
    typedef CFTypeRef (*PearsCreateDeviceProfileFunction)(CFStringRef, CFUUIDRef,
        CFStringRef);
    typedef CFURLRef (*PearsProfileURLFunction)(CFTypeRef);
    PearsDisplayUUIDFunction createUUID =
        (PearsDisplayUUIDFunction)PearsCoreGraphicsSymbol(
            "CGDisplayCreateUUIDFromDisplayID");
    PearsCreateDeviceProfileFunction createProfile =
        (PearsCreateDeviceProfileFunction)dlsym(RTLD_DEFAULT,
            "ColorSyncProfileCreateDeviceProfile");
    PearsProfileURLFunction getURL =
        (PearsProfileURLFunction)dlsym(RTLD_DEFAULT, "ColorSyncProfileGetURL");
    CFStringRef *displayDeviceClass =
        (CFStringRef *)dlsym(RTLD_DEFAULT, "kColorSyncDisplayDeviceClass");
    if (createUUID == NULL || createProfile == NULL || getURL == NULL ||
        displayDeviceClass == NULL || *displayDeviceClass == NULL)
        return nil;

    CFUUIDRef uuid = createUUID(displayID);
    if (uuid == NULL)
        return nil;
    CFTypeRef profile = createProfile(*displayDeviceClass, uuid, NULL);
    CFRelease(uuid);
    if (profile == NULL)
        return nil;
    CFURLRef url = getURL(profile);
    NSData *data = url != NULL ? [NSData dataWithContentsOfURL:
        (__bridge NSURL *)url] : nil;
    NSColorSpace *colorSpace = data != nil ?
        [[NSColorSpace alloc] initWithICCProfileData:data] : nil;
    CFRelease(profile);
    return colorSpace;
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
    if (!isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) ||
        !isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
        !isfinite(mainBounds.origin.y) || !isfinite(mainBounds.size.height) ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0 ||
        mainBounds.size.height <= 0.0)
        return NSZeroRect;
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
    dispatch_async(dispatch_get_main_queue(), ^{
        PearsRefreshScreens([NSScreen class]);
    });
}

static BOOL PearsReadScreenFrame(NSInteger screenNumber, NSRect *frame)
{
    if (frame == NULL)
        return NO;
    *frame = NSZeroRect;
    if (screenNumber < 0)
        return NO;
    uint32_t displayID = 0;
    BOOL hasDisplay = NO;
    @synchronized ([NSScreen class]) {
        if ((NSUInteger)screenNumber < NSScreenDisplayCount) {
            displayID = NSScreenDisplayIDs[screenNumber];
            hasDisplay = YES;
        }
    }
    if (hasDisplay) {
        *frame = PearsFrameForDisplay(displayID);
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
        if (isfinite(visible.origin.x) && isfinite(visible.origin.y) &&
            isfinite(visible.size.width) && isfinite(visible.size.height) &&
            visible.size.width > 0.0 && visible.size.height > 0.0 &&
            isfinite(displayBounds.origin.y) &&
            isfinite(displayBounds.size.height) &&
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
    uint32_t displayID = 0;
    PearsDisplayDepthFunction depthFunction =
        (PearsDisplayDepthFunction)PearsCoreGraphicsSymbol("CGDisplayBitsPerPixel");
    if (PearsDisplayIDForScreen(self.screenNumber, &displayID) &&
        depthFunction != NULL) {
        size_t bits = depthFunction(displayID);
        if (bits > 0 && bits <= INT_MAX)
            return (int)bits;
    }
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
    if (!isfinite(bounds.size.width) || bounds.size.width <= 0.0 ||
        pixels == 0)
        return 1.0;
    double scale = (double)pixels / bounds.size.width;
    return isfinite(scale) && scale > 0.0 ? scale : 1.0;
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
    uint32_t displayID = 0;
    if (PearsDisplayIDForScreen(self.screenNumber, &displayID)) {
        typedef CGColorSpaceRef (*PearsCopyDisplayColorSpaceFunction)(uint32_t);
        PearsCopyDisplayColorSpaceFunction copyColorSpace =
            (PearsCopyDisplayColorSpaceFunction)PearsCoreGraphicsSymbol(
                "CGDisplayCopyColorSpace");
        CGColorSpaceRef colorSpace = copyColorSpace != NULL ?
            copyColorSpace(displayID) : NULL;
        if (colorSpace != NULL) {
            NSColorSpace *result = [NSColorSpace colorSpaceForCGColorSpace:
                colorSpace];
            CGColorSpaceRelease(colorSpace);
            if (result != nil)
                return result;
        }

        /*
         * IODisplayProfile is an ICC data property on the display's IOKit
         * service.  Resolve it only after CoreGraphics has failed, and avoid
         * retaining either the registry value or the temporary NSColorSpace.
         */
        PearsDisplayServiceFunction displayService =
            (PearsDisplayServiceFunction)PearsCoreGraphicsSymbol(
                "CGDisplayIOServicePort");
        PearsRegistryPropertyFunction copyProperty =
            (PearsRegistryPropertyFunction)dlsym(RTLD_DEFAULT,
                "IORegistryEntryCreateCFProperty");
        uint32_t service = displayService != NULL ?
            displayService(displayID) : 0;
        CFStringRef profileKey = CFStringCreateWithCString(
            kCFAllocatorDefault, "IODisplayProfile",
            kCFStringEncodingUTF8);
        CFTypeRef profile = service != 0 && copyProperty != NULL &&
            profileKey != NULL ? copyProperty(service, profileKey,
                kCFAllocatorDefault, 0) : NULL;
        if (profileKey != NULL)
            CFRelease(profileKey);
        if (profile != NULL && CFGetTypeID(profile) == CFDataGetTypeID()) {
            NSData *profileData = (__bridge NSData *)profile;
            NSColorSpace *result = [[NSColorSpace alloc]
                initWithICCProfileData:profileData];
            CFRelease(profile);
            if (result != nil)
                return result;
        } else if (profile != NULL) {
            CFRelease(profile);
        }
    }
    if (PearsDisplayIDForScreen(self.screenNumber, &displayID)) {
        NSColorSpace *repositoryColorSpace =
            PearsColorSpaceFromColorSyncRepository(displayID);
        if (repositoryColorSpace != nil)
            return repositoryColorSpace;
    }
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
    double pixelWidth = screenFrame.size.width * scale;
    double pixelHeight = screenFrame.size.height * scale;
    if (!isfinite(pixelWidth) || pixelWidth < 0.0)
        pixelWidth = 0.0;
    if (!isfinite(pixelHeight) || pixelHeight < 0.0)
        pixelHeight = 0.0;
    NSArray *pixelCounts = @[@(pixelWidth), @(pixelHeight)];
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
    if (PearsDisplayIDForScreen(self.screenNumber, &displayID)) {
        description[@"NSDeviceDisplayID"] = @(displayID);
        PearsDisplayServiceFunction displayService =
            (PearsDisplayServiceFunction)PearsCoreGraphicsSymbol(
                "CGDisplayIOServicePort");
        PearsCopyDisplayInfoFunction copyDisplayInfo =
            (PearsCopyDisplayInfoFunction)dlsym(RTLD_DEFAULT,
                "IODisplayCreateInfoDictionary");
        uint32_t service = displayService != NULL ?
            displayService(displayID) : 0;
        CFDictionaryRef displayInfo = service != 0 && copyDisplayInfo != NULL ?
            copyDisplayInfo(service, 0) : NULL;
        if (displayInfo != NULL) {
            description[@"NSDeviceIOKit"] = (__bridge NSDictionary *)displayInfo;
            CFRelease(displayInfo);
        }
        PearsDisplayNameFunction nameFunction =
            (PearsDisplayNameFunction)PearsCoreGraphicsSymbol("CGDisplayCopyName");
        CFStringRef copiedName = nameFunction != NULL ?
            nameFunction(displayID) : NULL;
        NSString *displayName = copiedName != NULL ?
            (__bridge NSString *)copiedName : nil;
        BOOL hasDisplayName = displayName.length > 0;
        if (hasDisplayName)
            description[@"NSDeviceName"] = displayName;
        if (copiedName != NULL)
            CFRelease(copiedName);
        if (!hasDisplayName)
            description[@"NSDeviceName"] =
                [NSString stringWithFormat:@"Display %u", displayID];

        PearsDisplayUUIDFunction uuidFunction =
            (PearsDisplayUUIDFunction)PearsCoreGraphicsSymbol(
                "CGDisplayCreateUUIDFromDisplayID");
        CFUUIDRef uuid = uuidFunction != NULL ? uuidFunction(displayID) : NULL;
        if (uuid != NULL) {
            CFStringRef uuidString = CFUUIDCreateString(kCFAllocatorDefault, uuid);
            if (uuidString != NULL) {
                description[@"NSDeviceUUID"] = (__bridge NSString *)uuidString;
                CFRelease(uuidString);
            }
            CFRelease(uuid);
        }

        PearsDisplayRotationFunction rotationFunction =
            (PearsDisplayRotationFunction)PearsCoreGraphicsSymbol(
                "CGDisplayRotation");
        if (rotationFunction != NULL) {
            double rotation = rotationFunction(displayID);
            if (isfinite(rotation))
                description[@"NSDeviceRotation"] = @(rotation);
        }
        PearsCopyDisplayModeFunction copyMode =
            (PearsCopyDisplayModeFunction)PearsCoreGraphicsSymbol(
                "CGDisplayCopyDisplayMode");
        PearsModeRefreshRateFunction modeRate =
            (PearsModeRefreshRateFunction)PearsCoreGraphicsSymbol(
                "CGDisplayModeGetRefreshRate");
        PearsReleaseDisplayModeFunction releaseMode =
            (PearsReleaseDisplayModeFunction)PearsCoreGraphicsSymbol(
                "CGDisplayModeRelease");
        void *mode = copyMode != NULL ? copyMode(displayID) : NULL;
        if (mode != NULL) {
            double rate = modeRate != NULL ? modeRate(mode) : 0.0;
            if (isfinite(rate) && rate > 0.0)
                description[@"NSDeviceRefreshRate"] = @(rate);
            if (releaseMode != NULL)
                releaseMode(mode);
        }
        PearsCopyDisplayModesFunction copyModes =
            (PearsCopyDisplayModesFunction)PearsCoreGraphicsSymbol(
                "CGDisplayCopyAllDisplayModes");
        PearsModePixelsFunction modeWidth =
            (PearsModePixelsFunction)PearsCoreGraphicsSymbol(
                "CGDisplayModeGetPixelWidth");
        PearsModePixelsFunction modeHeight =
            (PearsModePixelsFunction)PearsCoreGraphicsSymbol(
                "CGDisplayModeGetPixelHeight");
        CFArrayRef modes = copyModes != NULL ? copyModes(displayID, NULL) : NULL;
        if (modes != NULL) {
            NSMutableArray *modeDescriptions = [NSMutableArray array];
            for (CFIndex index = 0; index < CFArrayGetCount(modes); index++) {
                void *candidate = (void *)CFArrayGetValueAtIndex(modes, index);
                size_t width = modeWidth != NULL ? modeWidth(candidate) : 0;
                size_t height = modeHeight != NULL ? modeHeight(candidate) : 0;
                double rate = modeRate != NULL ? modeRate(candidate) : 0.0;
                if (width == 0 || height == 0)
                    continue;
                NSMutableDictionary *entry = [@{
                    @"NSDeviceSize": @[@(width), @(height)]
                } mutableCopy];
                if (isfinite(rate) && rate > 0.0)
                    entry[@"NSDeviceRefreshRate"] = @(rate);
                [modeDescriptions addObject:entry];
            }
            if (modeDescriptions.count > 0)
                description[@"NSDeviceModeDescriptions"] = modeDescriptions;
            CFRelease(modes);
        }
    } else {
        // Deterministic fallback for disconnected or synthetic screens.
        description[@"NSDeviceName"] =
            [NSString stringWithFormat:@"Display %ld", (long)self.screenNumber];
    }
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
