// SPDX-License-Identifier: MIT
#import <AppKit/NSScreen.h>
#import <AppKit/NSColorSpace.h>
#import <Foundation/NSArray.h>
#include "window/ws_window_backend.h"
#include <ws_client.h>

static BOOL PearsReadScreenSize(int *width, int *height)
{
    ws_conn *connection = pears_ws_shared_connection();
    return connection != NULL && ws_conn_screen(connection, width, height) == 0 &&
           *width > 0 && *height > 0;
}

@implementation NSScreen

+ (instancetype)mainScreen
{
    static NSScreen *screen;
    @synchronized (self) {
        int width = 0;
        int height = 0;
        if (!PearsReadScreenSize(&width, &height))
            return nil;
        if (screen == nil)
            screen = [[self alloc] init];
        return screen;
    }
}

+ (NSArray *)screens
{
    NSScreen *screen = [self mainScreen];
    return screen == nil ? @[] : @[screen];
}

- (NSRect)frame
{
    int width = 0;
    int height = 0;
    if (!PearsReadScreenSize(&width, &height))
        return NSZeroRect;
    return NSMakeRect(0.0, 0.0, width, height);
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

- (NSColorSpace *)colorSpace
{
    // pearOS window surfaces are 8-bit BGRA and are interpreted as sRGB.
    return [NSColorSpace sRGBColorSpace];
}

- (NSInteger)screenNumber
{
    // The current transport exposes a single primary display.
    return 0;
}

@end
