// SPDX-License-Identifier: MIT
// Cross-link bounded NSScroller values, track geometry, and action delivery.
#import <AppKit/NSScroller.h>
#import <Foundation/NSNumber.h>
#import <math.h>

@interface NSEvent (PearsScrollerFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button;
@end

@interface PearsScrollerTarget : NSObject
@property (nonatomic) NSInteger actionCount;
- (void)scrolled:(id)sender;
@end

@implementation PearsScrollerTarget
- (void)scrolled:(id)sender
{
    if ([sender isKindOfClass:[NSScroller class]])
        self.actionCount++;
}
@end

int main(void)
{
    NSScroller *scroller = [[NSScroller alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 15.0)];
    if (scroller == nil || !scroller.isHorizontal ||
        scroller.scrollerStyle != NSScrollerStyleOverlay ||
        scroller.knobProportion <= 0.0)
        return 1;

    scroller.arrowsPosition = NSScrollerArrowsNone;
    [scroller setFloatValue:0.75f];
    if (fabs(scroller.doubleValue - 0.75) > 0.0001)
        return 2;
    [scroller setDoubleValue:-1.0];
    if (scroller.doubleValue != 0.0)
        return 3;
    [scroller setFloatValue:INFINITY];
    if (scroller.doubleValue != 0.0)
        return 4;
    [scroller setFloatValue:0.5f knobProportion:0.2];
    if (fabs(scroller.knobProportion - 0.2) > 0.0001)
        return 5;
    [scroller _incrementLine:nil];
    if (fabs(scroller.doubleValue - 0.55) > 0.0001 ||
        scroller.hitPart != NSScrollerIncrementLine)
        return 17;
    [scroller accessibilitySetValueAttribute:@(-0.25)];
    if (scroller.doubleValue != 0.0)
        return 18;
    [scroller accessibilitySetValueAttribute:@(0.4)];
    if (fabs([[scroller accessibilityValueAttribute] doubleValue] - 0.4) >
        0.0001)
        return 19;
    NSEvent *rightArrow = [[NSEvent alloc]
        initPearsWithType:NSEventTypeKeyDown keyCode:124
        location:NSZeroPoint button:0];
    [scroller keyDown:rightArrow];
    if (fabs(scroller.doubleValue - 0.45) > 0.0001)
        return 24;

    [scroller setDoubleValue:0.5];
    NSRect track = [scroller rectForPart:NSScrollerKnobSlot];
    NSPoint incrementPagePoint = NSMakePoint(NSMaxX(track) - 1.0,
                                              NSMidY(track));
    if ([scroller testPart:incrementPagePoint] != NSScrollerIncrementPage)
        return 6;
    PearsScrollerTarget *target = [[PearsScrollerTarget alloc] init];
    scroller.target = target;
    scroller.action = @selector(scrolled:);
    NSEvent *pageUp = [[NSEvent alloc]
        initPearsWithType:NSEventTypeLeftMouseDown keyCode:0
        location:incrementPagePoint button:0];
    [scroller mouseDown:pageUp];
    if (fabs(scroller.doubleValue - 1.0) > 0.0001 ||
        target.actionCount != 1)
        return 7;

    [scroller setFloatValue:0.5f knobProportion:0.2];
    NSRect knob = [scroller rectForPart:NSScrollerKnob];
    NSPoint knobCenter = NSMakePoint(NSMidX(knob), NSMidY(knob));
    if ([scroller testPart:knobCenter] != NSScrollerKnob)
        return 8;
    if ([scroller testPart:NSMakePoint(1.0, 7.0)] != NSScrollerDecrementPage)
        return 9;
    if (scroller.usableParts != NSAllScrollerParts)
        return 10;
    NSRect decrementPage = [scroller rectForPart:NSScrollerDecrementPage];
    NSRect incrementPage = [scroller rectForPart:NSScrollerIncrementPage];
    if (NSWidth(decrementPage) <= 0.0 || NSWidth(incrementPage) <= 0.0 ||
        NSMinX(decrementPage) != NSMinX(track) ||
        fabs(NSMaxX(decrementPage) - NSMinX(knob)) > 0.0001 ||
        fabs(NSMinX(incrementPage) - NSMaxX(knob)) > 0.0001 ||
        fabs(NSMaxX(incrementPage) - NSMaxX(track)) > 0.0001)
        return 20;

    NSEvent *pageDown = [[NSEvent alloc]
        initPearsWithType:NSEventTypeLeftMouseDown keyCode:0
        location:NSMakePoint(1.0, 7.0) button:0];
    [scroller mouseDown:pageDown];
    if (scroller.hitPart != NSScrollerDecrementPage ||
        scroller.doubleValue != 0.0 || target.actionCount != 2)
        return 11;

    [scroller setDoubleValue:0.5];
    knob = [scroller rectForPart:NSScrollerKnob];
    knobCenter = NSMakePoint(NSMidX(knob), NSMidY(knob));
    NSEvent *thumbDown = [[NSEvent alloc]
        initPearsWithType:NSEventTypeLeftMouseDown keyCode:0
        location:knobCenter button:0];
    NSEvent *thumbDrag = [[NSEvent alloc]
        initPearsWithType:NSEventTypeLeftMouseDragged keyCode:0
        location:NSMakePoint(80.0, knobCenter.y) button:0];
    NSEvent *thumbUp = [[NSEvent alloc]
        initPearsWithType:NSEventTypeLeftMouseUp keyCode:0
        location:NSMakePoint(80.0, knobCenter.y) button:0];
    [scroller mouseDown:thumbDown];
    if (fabs([scroller _thumbingDoubleValue] - scroller.doubleValue) > 0.0001 ||
        fabs([scroller _thumbingKnobProportion] - scroller.knobProportion) >
        0.0001)
        return 23;
    [scroller mouseDragged:thumbDrag];
    if (scroller.doubleValue <= 0.5 || target.actionCount != 3 ||
        fabs([scroller _thumbingDoubleValue] - scroller.doubleValue) > 0.0001)
        return 12;
    [scroller mouseUp:thumbUp];
    if (scroller.hitPart != NSScrollerNoPart ||
        fabs([scroller _thumbingDoubleValue] - scroller.doubleValue) > 0.0001)
        return 13;

    scroller.enabled = NO;
    if (scroller.usableParts != NSNoScrollerParts ||
        [scroller testPart:NSMakePoint(2.0, 2.0)] != NSScrollerNoPart)
        return 14;

    scroller.enabled = YES;
    [scroller setKnobProportion:1.0];
    if (!NSEqualRects([scroller rectForPart:NSScrollerDecrementPage],
                      NSZeroRect) ||
        !NSEqualRects([scroller rectForPart:NSScrollerIncrementPage],
                      NSZeroRect))
        return 21;
    if (scroller.usableParts != NSOnlyScrollerArrows ||
        [scroller testPart:NSMakePoint(1.0, 7.0)] != NSScrollerNoPart)
        return 15;
    NSRect decrementArrow = [scroller rectForPart:NSScrollerDecrementLine];
    if ([scroller testPart:NSMakePoint(NSMidX(decrementArrow),
                                       NSMidY(decrementArrow))] !=
        NSScrollerDecrementLine)
        return 16;
    scroller.arrowsPosition = NSScrollerArrowsNone;
    if (!NSEqualRects([scroller rectForPart:NSScrollerDecrementLine],
                      NSZeroRect) ||
        !NSEqualRects([scroller rectForPart:NSScrollerIncrementLine],
                      NSZeroRect))
        return 22;
    return 0;
}
