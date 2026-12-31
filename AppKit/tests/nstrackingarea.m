// SPDX-License-Identifier: MIT
#import <AppKit/NSTrackingArea.h>
#import <AppKit/NSView.h>
#import <Foundation/NSDictionary.h>

int main(void)
{
    NSDictionary *info = nil;
    NSTrackingArea *area = [[NSTrackingArea alloc]
        initWithRect:NSMakeRect(2, 3, 20, 12)
        options:NSTrackingMouseEnteredAndExited | NSTrackingMouseMoved
        owner:nil userInfo:info];
    if (area == nil || !NSEqualRects(area.rect, NSMakeRect(2, 3, 20, 12)) ||
        area.options != (NSTrackingMouseEnteredAndExited | NSTrackingMouseMoved))
        return 1;

    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 40, 30)];
    [view addTrackingArea:area];
    if (view.trackingAreas.count != 1 || view.trackingAreas[0] != area)
        return 1;
    [view removeTrackingArea:area];
    return view.trackingAreas.count == 0 ? 0 : 1;
}
