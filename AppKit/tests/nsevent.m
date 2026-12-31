// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>
#include <stdint.h>

@interface NSEvent (PearsMetadataTest)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
                           deltaX:(double)deltaX deltaY:(double)deltaY
                          precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
- (void)pearsSetPhase:(NSEventPhase)phase momentumPhase:(NSEventPhase)momentumPhase;
- (void)pearsSetEventNumber:(long long)eventNumber clickCount:(long long)clickCount
            coalescingCount:(uint32_t)coalescingCount;
@end

int main(void)
{
    NSEvent *boundedMouse = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown
        location:NSMakePoint(0, 0) modifierFlags:0 timestamp:0 windowNumber:0
        context:nil eventNumber:0 clickCount:0 pressure:2.0f];
    if (boundedMouse == nil || boundedMouse.pressure != 1.0f)
        return 1;
    NSEvent *invalidPressure = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown
        location:NSMakePoint(0, 0) modifierFlags:0 timestamp:0 windowNumber:0
        context:nil eventNumber:0 clickCount:0 pressure:__builtin_nanf("")];
    if (invalidPressure == nil || invalidPressure.pressure != 0.0f)
        return 1;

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
    NSEvent *pressure = [NSEvent otherEventWithType:NSEventTypePressure
        location:NSZeroPoint modifierFlags:0 timestamp:3 windowNumber:0
        context:nil subtype:0 data1:32768 data2:9];
    if (pressure == nil || pressure.type != NSEventTypePressure ||
        pressure.data1 != 32768 || pressure.data2 != 9 ||
        pressure.pressure < 0.49f || pressure.pressure > 0.51f)
        return 1;
    NSEvent *wheel = [[NSEvent alloc] initPearsWithType:NSEventTypeScrollWheel
        keyCode:0 location:NSMakePoint(0, 0) button:0 deltaX:1 deltaY:-2
        precise:YES modifierFlags:0];
    [wheel pearsSetPhase:NSEventPhaseChanged momentumPhase:NSEventPhaseBegan];
    if (wheel.phase != NSEventPhaseChanged || wheel.momentumPhase != NSEventPhaseBegan)
        return 1;
    NSEvent *mouse = [[NSEvent alloc] initPearsWithType:NSEventTypeLeftMouseDown
        keyCode:0 location:NSMakePoint(0, 0) button:0];
    [mouse pearsSetEventNumber:17 clickCount:2 coalescingCount:3];
    if (mouse.eventNumber != 17 || mouse.clickCount != 2)
        return 1;
    if ([NSEvent gestureEventWithType:NSEventTypeKeyDown
        location:NSMakePoint(0, 0) modifierFlags:0 timestamp:0 windowNumber:0
        context:nil subtype:0 deltaX:0 deltaY:0 deltaZ:0 phase:0] != nil)
        return 1;

    // TODO: Add coverage for window-number propagation through the live event queue.
    return 0;
}
