// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>
#import <Foundation/NSString.h>

@interface NSEvent (NativeBatchFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                        location:(NSPoint)location button:(NSInteger)button
                          deltaX:(double)deltaX deltaY:(double)deltaY
                         precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
- (void)pearsSetPhase:(NSEventPhase)phase momentumPhase:(NSEventPhase)momentumPhase;
@end

int main(void)
{
    NSEvent *key = [NSEvent keyEventWithType:NSEventTypeKeyDown
        location:NSMakePoint(3.0, 5.0) modifierFlags:NSEventModifierFlagCommand
        timestamp:9.0 windowNumber:17 context:nil characters:@"q"
        charactersIgnoringModifiers:@"q" isARepeat:1 keyCode:12];
    if (key == nil || key.keyCode != 12 || !key.isARepeat ||
        key.characters.length != 1 || key.charactersIgnoringModifiers.length != 1 ||
        key.modifierFlags != NSEventModifierFlagCommand ||
        key.windowNumber != 17 || key.locationInWindow.y != 5.0)
        return 1;

    NSEvent *mouse = [NSEvent mouseEventWithType:NSEventTypeOtherMouseDown
        location:NSMakePoint(8.0, 4.0) modifierFlags:NSEventModifierFlagShift
        timestamp:10.0 windowNumber:18 context:nil eventNumber:29
        clickCount:2 pressure:0.75f];
    if (mouse == nil || mouse.eventNumber != 29 || mouse.clickCount != 2 ||
        mouse.pressure != 0.75f || mouse.buttonNumber != 0)
        return 2;
    if ([NSEvent mouseEventWithType:NSEventTypeFlagsChanged
        location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0
        context:nil eventNumber:0 clickCount:0 pressure:0] != nil)
        return 3;
    if ([NSEvent otherEventWithType:(NSEventType)999 location:NSZeroPoint
        modifierFlags:0 timestamp:0 windowNumber:0 context:nil subtype:0
        data1:0 data2:0] != nil)
        return 4;
    if ([NSEvent eventWithEventRef:NULL] != nil)
        return 5;

    NSEvent *scroll = [[NSEvent alloc] initPearsWithType:NSEventTypeScrollWheel
        keyCode:0 location:NSZeroPoint button:0 deltaX:1.25 deltaY:-2.5
        precise:YES modifierFlags:0];
    [scroll pearsSetPhase:NSEventPhaseChanged momentumPhase:NSEventPhaseEnded];
    if (scroll.deltaX != 1.25 || scroll.deltaY != -2.5 ||
        scroll.scrollingDeltaX != 1.25 || scroll.scrollingDeltaY != -2.5 ||
        !scroll.hasPreciseScrollingDeltas || scroll.phase != NSEventPhaseChanged ||
        scroll.momentumPhase != NSEventPhaseEnded)
        return 6;
    NSEvent *magnify = [NSEvent otherEventWithType:NSEventTypeMagnify
        location:NSZeroPoint modifierFlags:0 timestamp:1 windowNumber:0
        context:nil subtype:2 data1:125 data2:7];
    if (magnify == nil || magnify.subtype != 2 || magnify.data1 != 125 ||
        magnify.data2 != 7 || magnify.deltaX != 1.25)
        return 7;
    NSEvent *swipe = [NSEvent otherEventWithType:NSEventTypeSwipe
        location:NSZeroPoint modifierFlags:0 timestamp:1 windowNumber:0
        context:nil subtype:0 data1:65536 data2:-131072];
    if (swipe == nil || swipe.deltaX != 1.0 || swipe.deltaY != -2.0)
        return 8;
    return 0;
}
