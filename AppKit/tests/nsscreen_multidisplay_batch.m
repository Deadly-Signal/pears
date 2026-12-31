// SPDX-License-Identifier: MIT
// Exercise NSScreen's active-display enumeration and stable ordered snapshots.
#import <AppKit/NSScreen.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSArray *screens = [NSScreen screens];
    if (screens.count == 0 || [NSScreen mainScreen] != screens.firstObject)
        return 1;
    if ([NSScreen deepestScreen] != screens.lastObject)
        return 2;
    for (NSUInteger index = 0; index < screens.count; index++) {
        NSScreen *screen = [screens objectAtIndex:index];
        if (screen.screenNumber != (NSInteger)index ||
            screen.frame.size.width <= 0 || screen.frame.size.height <= 0 ||
            screen.backingScaleFactor <= 0)
            return 3;
        NSRect local = NSMakeRect(17, 23, 101, 79);
        NSRect global = [screen convertRectToScreen:local];
        if (global.origin.x != screen.frame.origin.x + local.origin.x ||
            global.origin.y != screen.frame.origin.y + local.origin.y ||
            !NSEqualRects([screen convertRectFromScreen:global], local))
            return 4;
    }
    NSArray *again = [NSScreen screens];
    if (again.count != screens.count)
        return 5;
    for (NSUInteger index = 0; index < screens.count; index++)
        if ([again objectAtIndex:index] != [screens objectAtIndex:index])
            return 6;
    return 0;
}
