// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollView.h>
#import <AppKit/NSClipView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSScroller.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>
#import <objc/runtime.h>
#import <string.h>

@interface PearsScrollWheelRecorder : NSView {
@public
    NSUInteger receivedScrollWheelEvents;
}
@end
@implementation PearsScrollWheelRecorder
- (void)scrollWheel:(NSEvent *)event
{
    if (event.type == NSEventTypeScrollWheel)
        receivedScrollWheelEvents++;
}
@end

@interface NSView (PearsScrollIndicatorFixture)
- (double)pearsOverlayAlpha;
- (BOOL)pearsBeginTrackingAtPoint:(NSPoint)point;
- (BOOL)pearsDragToPoint:(NSPoint)point;
- (void)pearsEndTracking;
@end

@interface NSEvent (PearsScrollFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
                           deltaX:(double)deltaX deltaY:(double)deltaY
                          precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
- (void)pearsSetPhase:(NSEventPhase)phase momentumPhase:(NSEventPhase)momentumPhase;
@end

int main(void)
{
    Ivar scrollFlagsIvar = class_getInstanceVariable([NSScrollView class], "_sFlags");
    const char *scrollFlagsEncoding = scrollFlagsIvar != NULL ?
        ivar_getTypeEncoding(scrollFlagsIvar) : NULL;
    if (scrollFlagsIvar == NULL || ivar_getOffset(scrollFlagsIvar) != 0x228 ||
        scrollFlagsEncoding == NULL ||
        strncmp(scrollFlagsEncoding, "{?=", 3) != 0)
        return 29;
    Ivar locationIvar = class_getInstanceVariable([NSEvent class], "_location");
    Ivar flagsIvar = class_getInstanceVariable([NSEvent class], "_modifierFlags");
    Ivar windowIvar = class_getInstanceVariable([NSEvent class], "_window");
    Ivar dataIvar = class_getInstanceVariable([NSEvent class], "_data");
    Ivar finalIvar = class_getInstanceVariable([NSEvent class], "_previousCoalescedTouches");
    if (locationIvar == NULL || flagsIvar == NULL || windowIvar == NULL ||
        dataIvar == NULL || finalIvar == NULL || class_getInstanceSize([NSEvent class]) != 184 ||
        ivar_getOffset(locationIvar) != 8 || ivar_getOffset(flagsIvar) != 24 ||
        ivar_getOffset(windowIvar) != 32 || ivar_getOffset(dataIvar) != 48 ||
        ivar_getOffset(finalIvar) != 176)
        return 1;
    NSScrollView *scrollView = [[NSScrollView alloc] initWithFrame:NSMakeRect(0, 0, 240, 160)];
    NSView *document = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 480, 320)];
    scrollView.documentView = document;
    scrollView.allowsMagnification = YES;
    scrollView.minMagnification = 0.5;
    scrollView.maxMagnification = 2.0;
    [scrollView setMagnification:1.5 centeredAtPoint:NSMakePoint(40.0, 30.0)];
    if (scrollView.magnification != 1.5 ||
        document.frame.size.width != 720.0 ||
        document.frame.size.height != 480.0)
        return 33;
    [scrollView setMagnification:1.0];
    if (scrollView.magnification != 1.0 ||
        document.frame.size.width != 480.0 ||
        document.frame.size.height != 320.0)
        return 34;
    [scrollView scrollPoint:NSZeroPoint];
    scrollView.allowsMagnification = NO;
    scrollView.hasVerticalScroller = YES;
    scrollView.hasHorizontalScroller = YES;
    scrollView.autohidesScrollers = YES;
    if (scrollView.autoforwardsScrollWheelEvents)
        return 22;
    scrollView.autoforwardsScrollWheelEvents = YES;
    if (!scrollView.autoforwardsScrollWheelEvents)
        return 23;
    scrollView.autoforwardsScrollWheelEvents = NO;
    if (scrollView.autoforwardsScrollWheelEvents)
        return 24;
    PearsScrollWheelRecorder *scrollRecorder =
        [[PearsScrollWheelRecorder alloc] initWithFrame:NSZeroRect];
    scrollView.nextResponder = scrollRecorder;
    scrollView.autoforwardsScrollWheelEvents = YES;
    NSEvent *forwardedWheel = [[NSEvent alloc]
        initPearsWithType:NSEventTypeScrollWheel keyCode:0
        location:NSMakePoint(10, 12) button:0 deltaX:0 deltaY:-3 precise:NO
        modifierFlags:0];
    [scrollView scrollWheel:forwardedWheel];
    if (scrollRecorder->receivedScrollWheelEvents != 1)
        return 27;
    NSEvent *consumedWheel = [[NSEvent alloc]
        initPearsWithType:NSEventTypeScrollWheel keyCode:0
        location:NSMakePoint(10, 12) button:0 deltaX:0 deltaY:1 precise:NO
        modifierFlags:0];
    [scrollView scrollWheel:consumedWheel];
    if (scrollRecorder->receivedScrollWheelEvents != 1)
        return 28;
    scrollView.autoforwardsScrollWheelEvents = NO;
    scrollView.nextResponder = nil;
    scrollView.borderType = NSBezelBorder;
    NSColor *backgroundColor = [NSColor whiteColor];
    scrollView.backgroundColor = backgroundColor;
    scrollView.drawsBackground = YES;
    if (scrollView.backgroundColor != backgroundColor ||
        !scrollView.drawsBackground ||
        scrollView.contentView.backgroundColor != backgroundColor ||
        !scrollView.contentView.drawsBackground)
        return 11;
    scrollView.drawsBackground = NO;
    if (scrollView.drawsBackground || scrollView.contentView.drawsBackground)
        return 12;
    if (scrollView.subviews.count != 3 ||
        scrollView.contentView.frame.size.width != 227.0 ||
        scrollView.contentView.frame.size.height != 147.0)
        return 2;
    NSEdgeInsets insets = {5.0, 7.0, 11.0, 13.0};
    scrollView.contentInsets = insets;
    if (scrollView.contentInsets.top != 5.0 ||
        scrollView.contentInsets.left != 7.0 ||
        scrollView.contentInsets.bottom != 11.0 ||
        scrollView.contentInsets.right != 13.0 ||
        scrollView.contentView.frame.origin.x != 0.0 ||
        scrollView.contentView.frame.origin.y != 0.0 ||
        scrollView.contentView.frame.size.width != 227.0 ||
        scrollView.contentView.frame.size.height != 147.0 ||
        scrollView.documentVisibleRect.size.width != 207.0 ||
        scrollView.documentVisibleRect.size.height != 131.0)
        return 16;
    scrollView.scrollerStyle = NSScrollerStyleOverlay;
    [scrollView flashScrollers];
    NSView *insetVerticalIndicator = nil;
    for (NSView *subview in scrollView.subviews) {
        if (subview.frame.size.width == 8.0 &&
            subview.frame.size.height > 8.0)
            insetVerticalIndicator = subview;
    }
    if (insetVerticalIndicator == nil ||
        ![insetVerticalIndicator pearsBeginTrackingAtPoint:NSMakePoint(4, 140)] ||
        scrollView.contentView.bounds.origin.y <= 100.0)
        return 32;
    [insetVerticalIndicator pearsEndTracking];
    scrollView.scrollerStyle = NSScrollerStyleLegacy;
    scrollView.contentInsets = (NSEdgeInsets){-1.0, 0.0, 0.0, 0.0};
    if (scrollView.contentInsets.top != 5.0)
        return 17;
    scrollView.contentInsets = (NSEdgeInsets){0.0, 0.0, 0.0, 0.0};
    NSEvent *pageDown = [[NSEvent alloc]
        initPearsWithType:NSEventTypeKeyDown keyCode:121
        location:NSZeroPoint button:0 deltaX:0.0 deltaY:0.0 precise:NO
        modifierFlags:0];
    [scrollView keyDown:pageDown];
    if (scrollView.contentView.bounds.origin.y != 147.0)
        return 30;
    NSEvent *rightArrow = [[NSEvent alloc]
        initPearsWithType:NSEventTypeKeyDown keyCode:124
        location:NSZeroPoint button:0 deltaX:0.0 deltaY:0.0 precise:NO
        modifierFlags:0];
    [scrollView keyDown:rightArrow];
    if (scrollView.contentView.bounds.origin.x <= 0.0)
        return 31;
    [scrollView scrollClipView:scrollView.contentView toPoint:NSZeroPoint];
    NSScroller *customVertical = [[NSScroller alloc] initWithFrame:NSZeroRect];
    scrollView.verticalScroller = customVertical;
    if (scrollView.verticalScroller != customVertical ||
        !scrollView.hasVerticalScroller || customVertical.isHorizontal ||
        customVertical.superview != scrollView || customVertical.isHidden)
        return 13;
    [scrollView scrollClipView:scrollView.contentView toPoint:NSMakePoint(4, 8)];
    if (customVertical.knobProportion <= 0.0 ||
        customVertical.knobProportion >= 1.0 ||
        customVertical.doubleValue <= 0.0 ||
        customVertical.doubleValue > 1.0)
        return 15;
    scrollView.verticalScroller = nil;
    if (scrollView.verticalScroller != nil || scrollView.hasVerticalScroller ||
        customVertical.superview != nil)
        return 14;
    scrollView.hasVerticalScroller = YES;
    NSView *smallDocument = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 80, 60)];
    scrollView.documentView = smallDocument;
    if (scrollView.subviews.count != 1 ||
        scrollView.contentView.frame.size.width != 240.0 ||
        scrollView.contentView.frame.size.height != 160.0)
        return 3;
    NSScrollView *visibilityView = [[NSScrollView alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 160)];
    NSScroller *visibilityScroller = [[NSScroller alloc] initWithFrame:NSZeroRect];
    visibilityView.verticalScroller = visibilityScroller;
    visibilityView.autohidesScrollers = YES;
    visibilityView.documentView = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 80)];
    if (!visibilityScroller.isHidden)
        return 20;
    visibilityView.documentView = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 240)];
    if (visibilityScroller.isHidden)
        return 21;
    scrollView.documentView = document;
    if (scrollView.subviews.count != 3)
        return 4;
    [scrollView scrollClipView:scrollView.contentView toPoint:NSMakePoint(4, 8)];
    NSView *verticalIndicator = nil;
    for (NSView *subview in scrollView.subviews) {
        if (subview.frame.size.width == 13.0 && subview.frame.size.height > 13.0)
            verticalIndicator = subview;
    }
    if (verticalIndicator == nil ||
        ![verticalIndicator pearsBeginTrackingAtPoint:NSMakePoint(6, 140)] ||
        scrollView.contentView.bounds.origin.y <= 100.0)
        return 5;
    [verticalIndicator pearsEndTracking];
    [scrollView scrollClipView:scrollView.contentView toPoint:NSMakePoint(4, 8)];
    if (![verticalIndicator pearsBeginTrackingAtPoint:NSMakePoint(6, 6)] ||
        ![verticalIndicator pearsDragToPoint:NSMakePoint(6, 130)] ||
        scrollView.contentView.bounds.origin.y <= 160.0)
        return 6;
    [verticalIndicator pearsEndTracking];
    [scrollView scrollClipView:scrollView.contentView toPoint:NSMakePoint(4, 8)];
    scrollView.scrollerStyle = NSScrollerStyleOverlay;
    if (scrollView.contentView.frame.size.width != 240.0 ||
        scrollView.contentView.frame.size.height != 160.0 ||
        verticalIndicator.frame.size.width != 8.0 ||
        !verticalIndicator.isHidden ||
        [verticalIndicator pearsOverlayAlpha] != 0.0 ||
        scrollView.scrollerStyle != NSScrollerStyleOverlay)
        return 7;
    [scrollView flashScrollers];
    if (verticalIndicator.isHidden ||
        [verticalIndicator pearsOverlayAlpha] != 1.0)
        return 8;
    scrollView.hasHorizontalScroller = NO;
    [scrollView tile];
    [scrollView flashScrollers];
    NSView *horizontalIndicator = nil;
    for (NSView *subview in scrollView.subviews) {
        if (subview.frame.size.height == 8.0 &&
            subview.frame.size.width > 8.0)
            horizontalIndicator = subview;
    }
    if (horizontalIndicator == nil || !horizontalIndicator.isHidden ||
        [horizontalIndicator pearsOverlayAlpha] != 0.0)
        return 25;
    scrollView.hasHorizontalScroller = YES;
    [scrollView tile];
    [scrollView scrollClipView:scrollView.contentView toPoint:NSMakePoint(4, 8)];
    if (verticalIndicator.isHidden ||
        [verticalIndicator pearsOverlayAlpha] != 1.0)
        return 9;
    scrollView.scrollerStyle = NSScrollerStyleLegacy;
    if (scrollView.contentView.frame.size.width != 227.0 ||
        scrollView.contentView.frame.size.height != 147.0 ||
        verticalIndicator.isHidden ||
        [verticalIndicator pearsOverlayAlpha] != 1.0)
        return 10;
    verticalIndicator.hidden = YES;
    [scrollView flashScrollers];
    if (verticalIndicator.isHidden)
        return 26;
    NSEvent *wheel = [[NSEvent alloc]
        initPearsWithType:NSEventTypeScrollWheel keyCode:0
        location:NSMakePoint(10, 12) button:0 deltaX:6 deltaY:-3 precise:YES
        modifierFlags:NSEventModifierFlagShift];
    [wheel pearsSetPhase:NSEventPhaseBegan momentumPhase:NSEventPhaseNone];
    __block NSUInteger liveScrollStarts = 0;
    __block NSUInteger liveScrollUpdates = 0;
    __block NSUInteger liveScrollEnds = 0;
    id startObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSScrollViewWillStartLiveScrollNotification
                    object:scrollView queue:nil usingBlock:^(NSNotification *notification) {
            (void)notification;
            liveScrollStarts++;
        }];
    id updateObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSScrollViewDidLiveScrollNotification
                    object:scrollView queue:nil usingBlock:^(NSNotification *notification) {
            (void)notification;
            liveScrollUpdates++;
        }];
    id endObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:NSScrollViewDidEndLiveScrollNotification
                    object:scrollView queue:nil usingBlock:^(NSNotification *notification) {
            (void)notification;
            liveScrollEnds++;
        }];
    [scrollView scrollWheel:wheel];
    NSEvent *momentumWheel = [[NSEvent alloc]
        initPearsWithType:NSEventTypeScrollWheel keyCode:0
        location:NSMakePoint(10, 12) button:0 deltaX:0.25 deltaY:-0.5 precise:YES
        modifierFlags:0];
    [momentumWheel pearsSetPhase:NSEventPhaseEnded momentumPhase:NSEventPhaseBegan];
    [scrollView scrollWheel:momentumWheel];
    [momentumWheel pearsSetPhase:NSEventPhaseNone momentumPhase:NSEventPhaseChanged];
    [scrollView scrollWheel:momentumWheel];
    [momentumWheel pearsSetPhase:NSEventPhaseNone momentumPhase:NSEventPhaseEnded];
    [scrollView scrollWheel:momentumWheel];
    NSEvent *discreteWheel = [[NSEvent alloc]
        initPearsWithType:NSEventTypeScrollWheel keyCode:0
        location:NSMakePoint(10, 12) button:0 deltaX:0 deltaY:1 precise:NO
        modifierFlags:0];
    [scrollView scrollWheel:discreteWheel];
    [[NSNotificationCenter defaultCenter] removeObserver:startObserver];
    [[NSNotificationCenter defaultCenter] removeObserver:updateObserver];
    [[NSNotificationCenter defaultCenter] removeObserver:endObserver];
    return liveScrollStarts == 1 && liveScrollUpdates == 5 && liveScrollEnds == 1 &&
           scrollView.documentView == document &&
           scrollView.contentView != nil &&
           scrollView.contentView.superview == scrollView &&
           scrollView.contentView.bounds.origin.x == 10.75 &&
           scrollView.contentView.bounds.origin.y == 4.5 &&
           wheel.modifierFlags == NSEventModifierFlagShift &&
           wheel.scrollingDeltaX == 6 && wheel.scrollingDeltaY == -3 &&
           wheel.hasPreciseScrollingDeltas &&
           wheel.phase == NSEventPhaseBegan &&
           momentumWheel.momentumPhase == NSEventPhaseEnded &&
           scrollView.hasVerticalScroller && scrollView.hasHorizontalScroller &&
           scrollView.autohidesScrollers && scrollView.borderType == NSBezelBorder &&
           scrollView.documentVisibleRect.size.width == 227 &&
           scrollView.documentVisibleRect.size.height == 147 ? 0 : 1;
}
