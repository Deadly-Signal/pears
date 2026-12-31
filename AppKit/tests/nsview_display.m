// SPDX-License-Identifier: MIT
// Host/target fixture for the synchronous NSView drawing entry point.
#import <AppKit/NSView.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@interface NSEvent (PearsTrackingFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                        location:(NSPoint)location button:(NSInteger)button;
+ (NSEvent *)enterExitEventWithType:(NSEventType)type location:(NSPoint)location
                       modifierFlags:(NSEventModifierFlags)flags timestamp:(double)timestamp
                        windowNumber:(long long)windowNumber context:(id)context
                         eventNumber:(long long)eventNumber trackingNumber:(long long)trackingNumber
                            userData:(void *)userData;
@end
@interface NSView (PearsTrackingFixture)
- (void)pearsUpdateTrackingRectsForEvent:(NSEvent *)event;
- (void)pearsDispatchTrackingEvent:(NSEvent *)event;
- (void)pearsExitTrackingRects;
@end
@interface NSView (PearsCornerFixture)
- (void)_setObservingEffectiveCornerConfiguration:(BOOL)observing;
@end

@interface DisplayProbeView : NSView {
    NSRect _lastDirtyRect;
    unsigned _drawCount;
}
@property (nonatomic, readonly) unsigned drawCount;
@property (nonatomic, readonly) NSRect lastDirtyRect;
@property (nonatomic) NSInteger tag;
@property (nonatomic) unsigned hiddenCount;
@property (nonatomic) unsigned unhiddenCount;
@property (nonatomic) unsigned appearanceCount;
@end

@interface TrackingProbeView : NSView
@property (nonatomic) unsigned enteredCount;
@property (nonatomic) unsigned exitedCount;
@property (nonatomic, strong) NSEvent *lastTrackingEvent;
@end
@implementation TrackingProbeView
- (void)mouseEntered:(NSEvent *)event
{
    self.enteredCount++;
    self.lastTrackingEvent = event;
}
- (void)mouseExited:(NSEvent *)event
{
    self.exitedCount++;
    self.lastTrackingEvent = event;
}
@end

@implementation DisplayProbeView
- (unsigned)drawCount { return _drawCount; }
- (NSRect)lastDirtyRect { return _lastDirtyRect; }
- (void)drawRect:(NSRect)dirtyRect
{
    _lastDirtyRect = dirtyRect;
    _drawCount++;
}
- (void)viewDidHide { self.hiddenCount++; [super viewDidHide]; }
- (void)viewDidUnhide { self.unhiddenCount++; [super viewDidUnhide]; }
- (void)viewDidChangeEffectiveAppearance
{
    self.appearanceCount++;
    [super viewDidChangeEffectiveAppearance];
}
@end

int main(void)
{
    DisplayProbeView *view = [[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(7, 11, 320, 180)];
    if (view.needsDisplay || view.needsLayout)
        return 1;
    [view setNeedsDisplay:NO];
    [view setNeedsLayout:YES];
    if (view.needsDisplay || !view.needsLayout)
        return 1;
    [view setNeedsLayout:NO];
    if (view.wantsLayer || view.layer != nil)
        return 1;
    [view setWantsLayer:YES];
    if (!view.wantsLayer || !view.needsDisplay)
        return 1;
    [view setNeedsDisplay:NO];
    [view setWantsLayer:YES];
    if (view.needsDisplay)
        return 1;
    [view setWantsLayer:NO];
    if (view.wantsLayer || !view.needsDisplay)
        return 1;
    [view setNeedsDisplay:NO];
    CALayer *backingLayer = (CALayer *)[[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 1, 1)];
    [view setLayer:backingLayer];
    if (view.layer != backingLayer || !view.needsDisplay)
        return 1;
    [view setNeedsDisplay:NO];
    [view setLayer:backingLayer];
    if (view.needsDisplay)
        return 1;
    [view setLayer:nil];
    if (view.layer != nil || !view.needsDisplay)
        return 1;
    [view setNeedsDisplay:NO];
    [view setNeedsDisplay:YES];
    if (!view.needsDisplay || view.drawCount != 0)
        return 1;
    [view displayIfNeeded];
    if (view.needsDisplay || view.drawCount != 1)
        return 1;
    [view setNeedsDisplayInRect:NSMakeRect(300, 170, 20, 20)];
    if (!view.needsDisplay)
        return 1;
    [view setNeedsDisplay:NO];
    [view setNeedsDisplayInRect:NSMakeRect(400, 200, 10, 10)];
    [view setNeedsDisplayInRect:NSMakeRect(NAN, 0, 10, 10)];
    if (!view.needsDisplay)
        return 1;
    [view setNeedsDisplay:NO];
    [view setNeedsDisplayInRect:NSMakeRect(0, 0, 0, 10)];
    if (view.needsDisplay)
        return 1;
    if (view.cornerRadius != 0.0)
        return 1;
    view.cornerRadius = 8.5;
    if (view.cornerRadius != 8.5 || !view.needsDisplay)
        return 1;
    [view setNeedsDisplay:NO];
    view.cornerRadius = NAN;
    if (view.cornerRadius != 8.5 || view.needsDisplay)
        return 1;
    view.cornerRadius = 8.5;
    if (view.needsDisplay)
        return 1;
    [view display];
    NSRect dirty = view.lastDirtyRect;
    if (view.drawCount != 2 || dirty.origin.x != 0 || dirty.origin.y != 0 ||
        dirty.size.width != 320 || dirty.size.height != 180)
        return 1;
    [view setFrameOrigin:NSMakePoint(20, 30)];
    if (view.drawCount != 3)
        return 1;
    NSRect moved = view.lastDirtyRect;
    if (moved.origin.x != 0 || moved.origin.y != 0 ||
        moved.size.width != 320 || moved.size.height != 180)
        return 1;
    [view setFrameOrigin:NSMakePoint(20, 30)];
    if (view.drawCount != 3)
        return 1;

    [view setBounds:NSMakeRect(1, 2, 300, 170)];
    if (view.bounds.origin.x != 1 || view.bounds.origin.y != 2 ||
        view.bounds.size.width != 300 || view.bounds.size.height != 170 ||
        view.frame.origin.x != 20 || view.drawCount != 4)
        return 1;
    [view setBoundsOrigin:NSMakePoint(4, 6)];
    [view setBoundsSize:NSMakeSize(280, 160)];
    if (view.bounds.origin.x != 4 || view.bounds.origin.y != 6 ||
        view.bounds.size.width != 280 || view.bounds.size.height != 160 ||
        view.drawCount != 6)
        return 1;

    view.autoresizingMask = 0x25;
    if (view.autoresizingMask != 0x25)
        return 1;
    view.hidden = YES;
    if (!view.isHidden || !view.isHiddenOrHasHiddenAncestor || view.drawCount != 6)
        return 1;
    view.hidden = NO;
    if (view.isHidden || view.isHiddenOrHasHiddenAncestor || view.drawCount != 7)
        return 1;

    view.toolTip = @"View help";
    if (![view.toolTip isEqualToString:@"View help"])
        return 1;
    NSMutableString *mutableToolTip = [NSMutableString stringWithString:@"Mutable help"];
    view.toolTip = mutableToolTip;
    [mutableToolTip appendString:@" changed"];
    if (![view.toolTip isEqualToString:@"Mutable help"])
        return 1;
    view.toolTip = nil;
    if (view.toolTip != nil)
        return 1;

    DisplayProbeView *parent = [[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 100)];
    DisplayProbeView *child = [[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 20, 20)];
    [parent addSubview:child];
    NSView *cornerDependent = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 5, 5)];
    NSView *cornerIndependent = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 5, 5)];
    [parent addSubview:cornerDependent];
    [parent addSubview:cornerIndependent];
    [cornerDependent _setObservingEffectiveCornerConfiguration:YES];
    [cornerDependent setNeedsDisplay:NO];
    [cornerIndependent setNeedsDisplay:NO];
    [parent _viewDidChangeEffectiveCornerRadii];
    if (!cornerDependent.needsDisplay || cornerIndependent.needsDisplay)
        return 1;
    parent.hidden = YES;
    if (!child.isHiddenOrHasHiddenAncestor || [parent hitTest:NSMakePoint(2, 2)] != nil ||
        parent.hiddenCount != 1 || child.needsDisplay == NO)
        return 1;
    parent.hidden = NO;
    if (child.isHiddenOrHasHiddenAncestor || parent.unhiddenCount != 1)
        return 1;
    parent.tag = 41;
    child.tag = 42;
    if ([parent viewWithTag:41] != parent || [parent viewWithTag:42] != child ||
        [parent viewWithTag:43] != nil || [parent viewWithTag:-1] != nil)
        return 1;
    [parent setNeedsLayout:YES];
    if (!parent.needsLayout)
        return 1;
    [parent setNeedsLayout:NO];
    DisplayProbeView *layoutAncestor = [[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 200, 200)];
    DisplayProbeView *layoutParent = [[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSView *layoutChild = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 10, 10)];
    [layoutAncestor addSubview:layoutParent];
    [layoutAncestor setNeedsLayout:NO];
    [layoutParent setNeedsLayout:NO];
    [layoutParent addSubview:layoutChild];
    if (!layoutParent.needsLayout || layoutAncestor.needsLayout)
        return 1;
    [layoutChild setNeedsLayout:YES];
    [layoutChild setNeedsLayout:NO];
    [layoutAncestor setNeedsLayout:NO];
    [layoutParent setNeedsLayout:NO];
    [layoutChild invalidateIntrinsicContentSize];
    if (!layoutChild.needsLayout || !layoutParent.needsLayout ||
        layoutAncestor.needsLayout)
        return 1;
    [layoutChild setNeedsLayout:NO];
    [layoutChild removeFromSuperview];
    if (!layoutParent.needsLayout || layoutAncestor.needsLayout)
        return 1;
    [parent viewDidChangeEffectiveAppearance];
    if (parent.appearanceCount != 1 || child.appearanceCount != 1 ||
        !parent.needsDisplay || !child.needsDisplay)
        return 1;

    DisplayProbeView *otherParent = [[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSView *front = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    NSView *back = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    [parent addSubview:front];
    [parent addSubview:back];
    NSArray<NSView *> *ordered = parent.subviews;
    if (ordered.count != 3 || ordered[0] != child || ordered[1] != front ||
        ordered[2] != back)
        return 1;

    // Reparenting preserves one-parent ownership and appends at the top of
    // the destination z-order. Rejected cycles leave both trees untouched.
    unsigned oldParentDraws = parent.drawCount;
    unsigned destinationDraws = otherParent.drawCount;
    [otherParent addSubview:front];
    if (front.superview != otherParent || parent.subviews.count != 2 ||
        otherParent.subviews.count != 1 || otherParent.subviews[0] != front ||
        parent.drawCount != oldParentDraws + 1 ||
        otherParent.drawCount != destinationDraws + 1)
        return 1;
    [child addSubview:parent];
    [parent addSubview:parent];
    if (parent.superview != nil || child.superview != parent ||
        parent.subviews.count != 2)
        return 1;

    [front removeFromSuperview];
    [front removeFromSuperview];
    if (front.superview != nil || otherParent.subviews.count != 0)
        return 1;

    TrackingProbeView *trackingView = [[TrackingProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 100)];
    int userData = 17;
    NSTrackingRectTag trackingTag = [trackingView addTrackingRect:NSMakeRect(10, 10, 20, 20)
        owner:trackingView userData:&userData assumeInside:NO];
    NSEvent *inside = [[NSEvent alloc] initPearsWithType:NSEventTypeMouseMoved
        keyCode:0 location:NSMakePoint(15, 15) button:0];
    [trackingView pearsUpdateTrackingRectsForEvent:inside];
    if (trackingTag <= 0 || trackingView.enteredCount != 1 ||
        trackingView.lastTrackingEvent.type != NSEventTypeMouseEntered ||
        trackingView.lastTrackingEvent.trackingNumber != trackingTag ||
        trackingView.lastTrackingEvent.userData != &userData)
        return 1;
    NSEvent *outside = [[NSEvent alloc] initPearsWithType:NSEventTypeMouseMoved
        keyCode:0 location:NSMakePoint(80, 80) button:0];
    [trackingView pearsUpdateTrackingRectsForEvent:outside];
    if (trackingView.exitedCount != 1 ||
        trackingView.lastTrackingEvent.type != NSEventTypeMouseExited)
        return 1;
    [trackingView removeTrackingRect:trackingTag];
    [trackingView pearsUpdateTrackingRectsForEvent:inside];
    if (trackingView.enteredCount != 1)
        return 1;

    TrackingProbeView *serverTrackingView = [[TrackingProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 100)];
    NSTrackingRectTag serverTag = [serverTrackingView addTrackingRect:
        NSMakeRect(5, 5, 30, 30) owner:serverTrackingView userData:&userData assumeInside:NO];
    NSEvent *serverEnter = [NSEvent enterExitEventWithType:NSEventTypeMouseEntered
        location:NSMakePoint(10, 10) modifierFlags:0 timestamp:1.0 windowNumber:0
        context:nil eventNumber:serverTag trackingNumber:serverTag userData:&userData];
    [serverTrackingView pearsDispatchTrackingEvent:serverEnter];
    NSEvent *serverExit = [NSEvent enterExitEventWithType:NSEventTypeMouseExited
        location:NSMakePoint(40, 40) modifierFlags:0 timestamp:2.0 windowNumber:0
        context:nil eventNumber:serverTag trackingNumber:serverTag userData:&userData];
    [serverTrackingView pearsDispatchTrackingEvent:serverExit];
    if (serverTag <= 0 || serverTrackingView.enteredCount != 1 ||
        serverTrackingView.exitedCount != 1 ||
        serverTrackingView.lastTrackingEvent.trackingNumber != serverTag ||
        serverTrackingView.lastTrackingEvent.userData != &userData)
        return 1;
    [serverTrackingView pearsDispatchTrackingEvent:serverEnter];
    [serverTrackingView pearsExitTrackingRects];
    if (serverTrackingView.enteredCount != 2 || serverTrackingView.exitedCount != 2)
        return 1;

    DisplayProbeView *partial = [[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 80, 60)];
    DisplayProbeView *partialChild = [[DisplayProbeView alloc]
        initWithFrame:NSMakeRect(0, 0, 40, 30)];
    [partial addSubview:partialChild];
    [partial setNeedsDisplay:NO];
    [partialChild setNeedsDisplay:NO];
    [partialChild setNeedsDisplayInRect:NSMakeRect(5, 7, 10, 12)];
    if (!partial.needsDisplay || !partialChild.needsDisplay)
        return 1;
    [partialChild setNeedsDisplayInRect:NSMakeRect(12, 10, 10, 10)];
    [partialChild display];
    NSRect partialDirty = partialChild.lastDirtyRect;
    if (partialDirty.origin.x != 5 || partialDirty.origin.y != 7 ||
        partialDirty.size.width != 17 || partialDirty.size.height != 13)
        return 1;
    return 0;
}
