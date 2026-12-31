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
    NSEvent *gesture = [NSEvent gestureEventWithType:NSEventTypeMagnify
        location:NSMakePoint(2, 3) modifierFlags:0 timestamp:2 windowNumber:9
        context:nil subtype:0 deltaX:0.25 deltaY:-0.5 deltaZ:0
        phase:NSEventPhaseChanged];
    if (gesture == nil || gesture.type != NSEventTypeMagnify ||
        gesture.deltaX != 0.25 || gesture.deltaY != -0.5 ||
        gesture.phase != NSEventPhaseChanged)
        return 1;
    if ([NSEvent gestureEventWithType:NSEventTypeKeyDown
        location:NSMakePoint(0, 0) modifierFlags:0 timestamp:0 windowNumber:0
        context:nil subtype:0 deltaX:0 deltaY:0 deltaZ:0 phase:0] != nil)
        return 1;

    // TODO: Add coverage for window-number propagation through the live event queue.
    return 0;
}
