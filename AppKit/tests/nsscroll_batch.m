// SPDX-License-Identifier: MIT
// Batch checks for scroller parts, clip bounds and scroll-view integration.
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSScroller.h>
#import <math.h>

int main(void)
{
    NSScroller *scroller = [[NSScroller alloc]
        initWithFrame:NSMakeRect(0, 0, 15, 120)];
    scroller.arrowsPosition = NSScrollerArrowsNone;
    [scroller setFloatValue:0.25f knobProportion:0.5];
    const unsigned long long *parts = [scroller _accessibilitySupportedPartCodes];
    if (parts == NULL || parts[0] != NSScrollerDecrementLine ||
        ![scroller _accessibilityIsSupportedPartCode:NSScrollerKnob] ||
        [scroller _accessibilityIsSupportedPartCode:99])
        return 1;
    [scroller _setOverlayScrollerState:2 forceImmediately:YES];
    if (scroller.overlayScrollerKnobAlpha != 1.0 ||
        scroller.overlayScrollerTrackAlpha != 1.0)
        return 2;

    NSScrollView *scrollView = [[NSScrollView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSView *document = [[NSView alloc]
        initWithFrame:NSMakeRect(20, 30, 300, 200)];
    scrollView.documentView = document;
    NSClipView *clip = scrollView.contentView;
    [scrollView scrollClipView:clip toPoint:NSMakePoint(500, 500)];
    if (clip.bounds.origin.x != 500 || clip.bounds.origin.y != 500 ||
        scrollView.documentView != document ||
        !NSEqualRects(scrollView.documentVisibleRect, clip.documentVisibleRect))
        return 3;
    [document setFrame:NSMakeRect(20, 30, 400, 250)];
    if (clip.contentSize.width != 400 || clip.contentSize.height != 250)
        return 4;
    [clip setContentSize:NSMakeSize(NAN, INFINITY)];
    if (!isfinite(clip.contentSize.width) || !isfinite(clip.contentSize.height))
        return 5;
    return 0;
}
