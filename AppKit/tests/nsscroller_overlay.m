// SPDX-License-Identifier: MIT
// Verify Tahoe-style overlay scroller geometry, visibility and accessibility parts.
#import <AppKit/NSScroller.h>
#import <AppKit/NSAccessibilityElement.h>
#import <math.h>

int main(void)
{
    NSScroller *scroller = [[NSScroller alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 15.0, 160.0)];
    if (scroller == nil || scroller.isHorizontal ||
        scroller.scrollerStyle != NSScrollerStyleOverlay)
        return 1;

    scroller.arrowsPosition = NSScrollerArrowsNone;
    [scroller setFloatValue:0.5f knobProportion:0.1];
    NSRect bounds = scroller.bounds;
    NSRect track = [scroller rectForPart:NSScrollerKnobSlot];
    NSRect knob = [scroller rectForPart:NSScrollerKnob];
    if (NSWidth(track) >= NSWidth(bounds) ||
        NSHeight(knob) < 25.9 || NSHeight(knob) >= NSHeight(track))
        return 2;
    if (!NSEqualRects([scroller rectForPart:NSScrollerIncrementLine],
                      NSZeroRect) ||
        !NSEqualRects([scroller rectForPart:NSScrollerDecrementLine],
                      NSZeroRect) ||
        [scroller testPart:NSMakePoint(NSMidX(knob), NSMidY(knob))] !=
            NSScrollerKnob)
        return 8;
    if ([scroller _overlayScrollerState] != 0 ||
        scroller.overlayScrollerKnobAlpha != 0.0 ||
        scroller.overlayScrollerTrackAlpha != 0.0)
        return 3;

    [scroller _setOverlayScrollerState:1 forceImmediately:YES];
    if (scroller.overlayScrollerKnobAlpha != 1.0 ||
        scroller.overlayScrollerTrackAlpha != 1.0)
        return 4;
    scroller.overlayScrollerKnobAlpha = 0.4;
    scroller.overlayScrollerTrackAlpha = NAN;
    if (fabs(scroller.overlayScrollerKnobAlpha - 0.4) > 0.0001 ||
        scroller.overlayScrollerTrackAlpha != 0.0)
        return 5;

    if (![scroller _accessibilityIsSupportedPartCode:NSScrollerKnob] ||
        ![scroller _accessibilityIsSupportedPartCode:NSScrollerKnobSlot] ||
        [scroller _accessibilityIsSupportedPartCode:99] ||
        [scroller _accessibilityUIElementForPartCode:NSScrollerKnob] == scroller ||
        [scroller _accessibilityUIElementForPartCode:NSScrollerKnob] ==
            [scroller _accessibilityUIElementForPartCode:NSScrollerKnobSlot] ||
        [[scroller accessibilityChildrenAttribute] count] < 2 ||
        ![[scroller accessibilityRoleAttribute]
            isEqualToString:NSAccessibilityScrollBarRole] ||
        [[scroller accessibilityValueAttribute] doubleValue] != 0.5)
        return 6;
    NSAccessibilityElement *thumb =
        [scroller _accessibilityUIElementForPartCode:NSScrollerKnob];
    if (thumb.accessibilityRole != NSAccessibilityButtonRole ||
        ![thumb.accessibilityLabel isEqual:@"Scroll thumb"] ||
        ![thumb accessibilityPerformIncrement] ||
        fabs(scroller.doubleValue - 0.55) > 0.0001)
        return 9;
    scroller.enabled = NO;
    if ([scroller _accessibilityIsSupportedPartCode:NSScrollerKnob] ||
        [scroller _accessibilityUIElementForPartCode:NSScrollerKnob] != nil)
        return 7;
    return 0;
}
