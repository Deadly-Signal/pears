// SPDX-License-Identifier: MIT
// Cross-link bounded NSScroller values, track geometry, and action delivery.
#import <AppKit/NSScroller.h>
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

    NSRect knob = [scroller rectForPart:NSScrollerKnob];
    NSPoint knobCenter = NSMakePoint(NSMidX(knob), NSMidY(knob));
    if ([scroller testPart:knobCenter] != NSScrollerKnob)
        return 6;
    if ([scroller testPart:NSMakePoint(1.0, 7.0)] != NSScrollerDecrementPage)
        return 7;
    if (scroller.usableParts != NSAllScrollerParts)
        return 8;

    PearsScrollerTarget *target = [[PearsScrollerTarget alloc] init];
    scroller.target = target;
    scroller.action = @selector(scrolled:);
    NSEvent *pageDown = [[NSEvent alloc]
        initPearsWithType:NSEventTypeLeftMouseDown keyCode:0
        location:NSMakePoint(1.0, 7.0) button:0];
    [scroller mouseDown:pageDown];
    if (scroller.hitPart != NSScrollerDecrementPage ||
        scroller.doubleValue >= 0.5 || target.actionCount != 1)
        return 9;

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
    [scroller mouseDragged:thumbDrag];
    if (scroller.doubleValue <= 0.5 || target.actionCount != 2)
        return 10;
    [scroller mouseUp:thumbUp];
    if (scroller.hitPart != NSScrollerNoPart)
        return 11;

    scroller.enabled = NO;
    if (scroller.usableParts != NSNoScrollerParts ||
        [scroller testPart:NSMakePoint(2.0, 2.0)] != NSScrollerNoPart)
        return 12;
    return 0;
}
