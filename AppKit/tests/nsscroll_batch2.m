// SPDX-License-Identifier: MIT
// Scroll integration checks for live notifications and overlay animation state.
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSScroller.h>
#import <math.h>

int main(void)
{
    NSScrollView *scrollView = [[NSScrollView alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 100)];
    NSView *document = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 400, 300)];
    scrollView.documentView = document;
    scrollView.hasVerticalScroller = YES;
    scrollView.scrollerStyle = NSScrollerStyleOverlay;
    NSScroller *scroller = scrollView.verticalScroller;
    if (scroller == nil || scroller.scrollerStyle != NSScrollerStyleOverlay)
        return 1;
    [scroller _setOverlayScrollerState:2 forceImmediately:YES];
    if (scroller.overlayScrollerKnobAlpha != 1.0)
        return 2;
    [scroller _setOverlayScrollerState:0 forceImmediately:NO];
    if (scroller.overlayScrollerKnobAlpha != 1.0)
        return 3;
    [scroller _setOverlayScrollerState:2 forceImmediately:YES];
    if (scroller.overlayScrollerKnobAlpha != 1.0)
        return 4;

    NSClipView *clip = scrollView.contentView;
    [scrollView scrollClipView:clip toPoint:NSMakePoint(40, 30)];
    if (!isfinite(clip.bounds.origin.x) || !isfinite(clip.bounds.origin.y) ||
        scrollView.documentView != document)
        return 5;
    return 0;
}
