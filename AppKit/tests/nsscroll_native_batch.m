// SPDX-License-Identifier: MIT
// Native-style scrolling overhang and overlay-state regression checks.
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSScroller.h>
#import <Foundation/NSArray.h>

int main(void)
{
    NSClipView *clip = [[NSClipView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSView *document = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 180)];
    clip.documentView = document;
    [clip setBoundsOrigin:NSMakePoint(-12, -8)];
    NSArray *overhangs = [clip _overhangSubviews];
    if ([overhangs count] == 0)
        return 1;
    for (NSView *view in overhangs) {
        if (view.superview != clip || NSWidth(view.frame) <= 0.0 ||
            NSHeight(view.frame) <= 0.0)
            return 2;
    }
    [clip setBoundsOrigin:NSMakePoint(0, 0)];
    if ([[clip _overhangSubviews] count] != 0)
        return 3;

    NSScroller *scroller = [[NSScroller alloc]
        initWithFrame:NSMakeRect(0, 0, 12, 120)];
    [scroller _setOverlayScrollerState:2 forceImmediately:YES];
    if (scroller.overlayScrollerKnobAlpha != 1.0 ||
        scroller.overlayScrollerTrackAlpha != 1.0)
        return 4;
    [scroller _setOverlayScrollerState:0 forceImmediately:NO];
    if ([scroller _overlayScrollerState] != 0)
        return 5;
    return 0;
}
