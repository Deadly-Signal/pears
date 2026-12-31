// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>
#import <CoreGraphics/CGEvent.h>
#import <CoreFoundation/CoreFoundation.h>
#import <Foundation/NSString.h>

int main(void)
{
    CGEventRef keyRef = CGEventCreateKeyboardEvent(NULL, 42, true);
    if (keyRef == NULL)
        return 1;
    CGEventSetFlags(keyRef, kCGEventFlagMaskCommand);
    CGEventKeyboardSetUnicodeString(keyRef, 1, (const UniChar[]){'x'});
    NSEvent *key = [NSEvent eventWithEventRef:keyRef];
    if (key == nil || key.type != NSEventTypeKeyDown || key.keyCode != 42 ||
        key.characters.length != 1 ||
        key.charactersIgnoringModifiers.length != 1 ||
        key.modifierFlags != NSEventModifierFlagCommand || key.eventRef == NULL)
        return 2;
    CFRelease(keyRef);

    CGEventRef mouseRef = CGEventCreateMouseEvent(NULL, kCGEventLeftMouseDown,
                                                   CGPointMake(7.0, 9.0),
                                                   kCGMouseButtonLeft);
    if (mouseRef == NULL)
        return 3;
    CGEventSetIntegerValueField(mouseRef, kCGMouseEventNumber, 51);
    CGEventSetIntegerValueField(mouseRef, kCGMouseEventClickState, 2);
    CGEventSetDoubleValueField(mouseRef, kCGMouseEventPressure, 0.5);
    NSEvent *mouse = [NSEvent eventWithEventRef:mouseRef];
    if (mouse == nil || mouse.type != NSEventTypeLeftMouseDown ||
        mouse.eventNumber != 51 || mouse.clickCount != 2 ||
        mouse.locationInWindow.x != 7.0 || mouse.pressure != 0.5f)
        return 4;
    CFRelease(mouseRef);

    CGEventRef scrollRef = CGEventCreateScrollWheelEvent(NULL,
        kCGScrollEventUnitPixel, 2, 3, -4);
    if (scrollRef == NULL)
        return 5;
    CGEventSetIntegerValueField(scrollRef, kCGScrollWheelEventIsContinuous, 1);
    CGEventSetIntegerValueField(scrollRef, kCGScrollWheelEventScrollPhase,
                                NSEventPhaseChanged);
    CGEventSetIntegerValueField(scrollRef, kCGScrollWheelEventMomentumPhase,
                                NSEventPhaseEnded);
    NSEvent *scroll = [NSEvent eventWithEventRef:scrollRef];
    if (scroll == nil || scroll.type != NSEventTypeScrollWheel ||
        !scroll.hasPreciseScrollingDeltas || scroll.phase != NSEventPhaseChanged ||
        scroll.momentumPhase != NSEventPhaseEnded || scroll.deltaY != 3.0 ||
        scroll.deltaX != -4.0)
        return 6;
    CGEventRef tabletRef = CGEventCreate(NULL);
    if (tabletRef == NULL)
        return 7;
    CGEventSetType(tabletRef, kCGEventTabletPointer);
    CGEventSetIntegerValueField(tabletRef, kCGMouseEventSubtype, 1);
    CGEventSetIntegerValueField(tabletRef, kCGMouseEventButtonNumber, 2);
    CGEventSetDoubleValueField(tabletRef, kCGTabletEventPointPressure, 0.75);
    CGEventSetDoubleValueField(tabletRef, kCGTabletEventTiltX, 0.25);
    CGEventSetDoubleValueField(tabletRef, kCGTabletEventTiltY, -0.5);
    CGEventSetIntegerValueField(tabletRef, kCGTabletEventDeviceID, 17);
    CGEventSetIntegerValueField(tabletRef, kCGTabletEventVendor1, 23);
    NSEvent *tablet = [NSEvent eventWithEventRef:tabletRef];
    if (tablet == nil || tablet.type != NSEventTypeTabletPoint ||
        tablet.data1 != 1 || tablet.data2 != 2 || tablet.pressure != 0.75f) {
        CFRelease(tabletRef);
        return 8;
    }
    CFRelease(tabletRef);
    CGEventRef proximityRef = CGEventCreate(NULL);
    if (proximityRef == NULL)
        return 9;
    CGEventSetType(proximityRef, kCGEventTabletProximity);
    CGEventSetIntegerValueField(proximityRef, kCGTabletProximityEventVendorID, 31);
    CGEventSetIntegerValueField(proximityRef, kCGTabletProximityEventTabletID, 47);
    CGEventSetIntegerValueField(proximityRef, kCGTabletProximityEventEnterProximity, 1);
    NSEvent *proximity = [NSEvent eventWithEventRef:proximityRef];
    if (proximity == nil || proximity.type != NSEventTypeTabletProximity ||
        proximity.data1 != 31 || proximity.data2 != 47) {
        CFRelease(proximityRef);
        return 10;
    }
    CFRelease(proximityRef);
    CFRelease(scrollRef);
    return [NSEvent eventWithEventRef:NULL] == nil ? 0 : 7;
}
