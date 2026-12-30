// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>

int main(void)
{
    NSEvent *event = [NSEvent enterExitEventWithType:NSEventTypeMouseEntered
        location:NSMakePoint(12.0, 34.0) modifierFlags:0 timestamp:1.0
        windowNumber:73 context:nil eventNumber:4 trackingNumber:5 userData:NULL];
    if (event == nil || event.windowNumber != 73 ||
        event.type != NSEventTypeMouseEntered || event.eventNumber != 4 ||
        event.trackingNumber != 5 || event.userData != NULL)
        return 1;

    // TODO: Add coverage for window-number propagation through the live event queue.
    return 0;
}
