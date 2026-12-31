// SPDX-License-Identifier: MIT
// Verify NSScroller repeat actions, expanded overlay hit geometry and cleanup.
#import <AppKit/NSScroller.h>
#import <AppKit/NSEvent.h>
#import <math.h>

@interface NSEvent (PearsScrollerTrackingFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end

@interface NSScroller (PearsScrollerTrackingTest)
- (void)_repeatTrackingAction;
@end

int main(void)
{
    NSScroller *scroller = [[NSScroller alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 15.0, 160.0)];
    [scroller setFloatValue:0.5f knobProportion:0.2];
    NSRect knob = [scroller rectForPart:NSScrollerKnob];
    if ([scroller testPart:NSMakePoint(NSMidX(knob), 1.0)] != NSScrollerKnob)
        return 1;

    [scroller _setHitPart:NSScrollerIncrementLine];
    [scroller _repeatTrackingAction];
    if (fabs(scroller.doubleValue - 0.55) > 0.0001)
        return 2;
    [scroller _setHitPart:(NSScrollerPart)99];
    if (scroller.hitPart != NSScrollerNoPart)
        return 6;
    [scroller _setHitPart:NSScrollerDecrementPage];
    [scroller _repeatTrackingAction];
    if (fabs(scroller.doubleValue - 0.0) > 0.0001)
        return 3;

    [scroller setDoubleValue:0.5];
    NSEvent *pageDown = [[NSEvent alloc]
        initPearsWithType:NSEventTypeKeyDown keyCode:116
        location:NSZeroPoint button:0];
    [scroller keyDown:pageDown];
    if (scroller.doubleValue != 0.0)
        return 4;
    [scroller mouseUp:nil];
    if (scroller.hitPart != NSScrollerNoPart)
        return 5;
    return 0;
}
