// SPDX-License-Identifier: MIT
#import <AppKit/NSEvent.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSString.h>

int main(void)
{
    NSGraphicsContext *context = [[NSGraphicsContext alloc] initWithCGContext:NULL];
    NSEvent *key = [NSEvent keyEventWithType:NSEventTypeKeyDown
        location:NSMakePoint(4.0, 7.0) modifierFlags:NSEventModifierFlagCommand
        timestamp:12.5 windowNumber:42 context:context characters:@"x"
        charactersIgnoringModifiers:@"x" isARepeat:0 keyCode:7];
    if (key == nil || key.type != NSEventTypeKeyDown || key.keyCode != 7 ||
        key.windowNumber != 42 || key.timestamp != 12.5 ||
        key.characters.length != 1 || key.charactersIgnoringModifiers.length != 1 ||
        key.locationInWindow.x != 4.0 || key.isARepeat)
        return 1;

    NSEvent *mouse = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown
        location:NSMakePoint(1.0, 2.0) modifierFlags:0 timestamp:1.0
        windowNumber:9 context:nil eventNumber:11 clickCount:2 pressure:0.5f];
    if (mouse == nil || mouse.eventNumber != 11 || mouse.clickCount != 2 ||
        mouse.buttonNumber != 0 || mouse.pressure != 0.5f)
        return 2;

    NSEvent *misc = [NSEvent otherEventWithType:NSEventTypeApplicationDefined
        location:NSZeroPoint modifierFlags:0 timestamp:2.0 windowNumber:0 context:nil
        subtype:4 data1:17 data2:23];
    if (misc == nil || misc.subtype != 4 || misc.data1 != 17 || misc.data2 != 23)
        return 4;

    [context saveGraphicsState];
    context.patternPhase = CGPointMake(3.0, 5.0);
    context.shouldAntialias = 0;
    [context restoreGraphicsState];
    if (context.patternPhase.x != 0.0 || context.shouldAntialias != 1)
        return 3;

    NSRectFillUsingOperation(NSMakeRect(0, 0, 4, 4), NSCompositeCopy);
    NSFrameRect(NSMakeRect(0, 0, 4, 4));
    NSRectClipList(NULL, 0);
    return 0;
}
