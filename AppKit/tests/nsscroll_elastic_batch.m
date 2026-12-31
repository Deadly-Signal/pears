// SPDX-License-Identifier: MIT
// Focused scroll elasticity, overhang, appearance and accessibility checks.
#import <AppKit/NSClipView.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSScroller.h>
#import <Foundation/NSArray.h>
#import <math.h>

int main(void)
{
    NSScrollView *view = [[NSScrollView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 100.0, 80.0)];
    NSView *document = [[NSView alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 300.0, 240.0)];
    view.documentView = document;
    if (view.horizontalScrollElasticity != NSScrollElasticityAutomatic ||
        view.verticalScrollElasticity != NSScrollElasticityAutomatic)
        return 1;
    view.horizontalScrollElasticity = NSScrollElasticityNone;
    view.verticalScrollElasticity = NSScrollElasticityAllowed;
    if (view.horizontalScrollElasticity != NSScrollElasticityNone ||
        view.verticalScrollElasticity != NSScrollElasticityAllowed)
        return 2;

    NSClipView *clip = view.contentView;
    [clip _setDontConstrainScroll:YES];
    [clip setBoundsOrigin:NSMakePoint(-12.0, -8.0)];
    [clip _setDontConstrainScroll:NO];
    [clip _updateOverhangSubviewsIfNeeded];
    if ([clip _overhangSubviews].count == 0)
        return 3;
    [clip _removeOverhangSubviewsIfNeeded];
    if ([clip _overhangSubviews].count != 0)
        return 4;

    NSScroller *scroller = [[NSScroller alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, 14.0, 120.0)];
    scroller.knobStyle = NSScrollerKnobStyleDark;
    [scroller setFloatValue:0.5f knobProportion:0.25];
    if (![scroller _accessibilityIsSupportedPartCode:NSScrollerKnob] ||
        !isfinite(scroller.overlayScrollerKnobAlpha))
        return 5;
    return 0;
}
