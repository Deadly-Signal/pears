// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSScrollView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNotification.h>
#import <math.h>

@interface NSEvent (PearsClipScrollFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                         location:(NSPoint)location button:(NSInteger)button
                           deltaX:(double)deltaX deltaY:(double)deltaY
                          precise:(BOOL)precise modifierFlags:(NSEventModifierFlags)flags;
- (void)pearsSetPhase:(NSEventPhase)phase momentumPhase:(NSEventPhase)momentumPhase;
@end
@interface NSClipView (PearsClipAlignmentFixture)
- (void)_setDocumentViewAlignment:(unsigned long long)alignment;
- (void)_pinDocRect;
@end

@interface PearsClipViewSpyColor : NSColor
@property (nonatomic) NSUInteger fillCount;
@end

@implementation PearsClipViewSpyColor
- (void)setFill { self.fillCount++; }
@end

int main(void)
{
    NSClipView *clip = [[NSClipView alloc] initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSView *document = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200)];
    clip.documentView = document;
    clip.contentInsets = (NSEdgeInsets){ 4, 5, 6, 7 };
    [clip scrollToPoint:NSMakePoint(500, 500)];
    NSRect visible = clip.documentVisibleRect;
    if (clip.documentView != document || clip.documentRect.size.width != 300 ||
        clip.contentInsets.left != 5 || visible.origin.x != 212 ||
        visible.origin.y != 130 || visible.size.width != 88 ||
        visible.size.height != 70)
        return 1;
    clip.contentInsets = (NSEdgeInsets){ NAN, -2, INFINITY, 7 };
    if (clip.contentInsets.top != 0 || clip.contentInsets.left != 0 ||
        clip.contentInsets.bottom != 0 || clip.contentInsets.right != 7)
        return 10;
    PearsClipViewSpyColor *spyColor = [[PearsClipViewSpyColor alloc] init];
    clip.backgroundColor = spyColor;
    [clip drawRect:NSMakeRect(0, 0, 20, 20)];
    if (spyColor.fillCount != 1)
        return 14;
    clip.drawsBackground = NO;
    [clip drawRect:NSMakeRect(0, 0, 20, 20)];
    if (spyColor.fillCount != 1)
        return 15;
    clip.drawsBackground = YES;
    [clip drawRect:NSMakeRect(100, 80, 10, 10)];
    if (spyColor.fillCount != 1)
        return 16;

    clip.contentSize = NSMakeSize(320, 180);
    [clip scrollToPoint:NSMakePoint(500, 500)];
    NSPoint origin = clip.bounds.origin;
    if (origin.x != 500 || origin.y != 500)
        return 7;
    [clip scrollToPoint:NSMakePoint(NAN, INFINITY)];
    if (clip.bounds.origin.x != origin.x ||
        clip.bounds.origin.y != origin.y)
        return 2;
    NSClipView *empty = [[NSClipView alloc]
        initWithFrame:NSMakeRect(0, 0, 40, 30)];
    empty.contentSize = NSMakeSize(90, 70);
    if (empty.documentRect.size.width != 90 ||
        empty.documentRect.size.height != 70)
        return 8;
    NSClipView *constrained = [[NSClipView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 80)];
    constrained.documentView = [[NSView alloc]
        initWithFrame:NSMakeRect(20, 30, 300, 200)];
    [constrained _setDocumentViewAlignment:1];
    NSPoint overlap = [constrained constrainScrollPoint:NSMakePoint(210, 180)];
    NSPoint before = [constrained constrainScrollPoint:NSMakePoint(-200, -200)];
    NSPoint after = [constrained constrainScrollPoint:NSMakePoint(500, 500)];
    if (overlap.x != 210 || overlap.y != 180 || before.x != -80 ||
        before.y != -50 || after.x != 320 || after.y != 230)
        return 9;
    NSRect constrainedBounds = [constrained constrainBoundsRect:
        NSMakeRect(500, -200, 120, 90)];
    if (constrainedBounds.origin.x != 320 ||
        constrainedBounds.origin.y != -50 ||
        constrainedBounds.size.width != 120 ||
        constrainedBounds.size.height != 90 ||
        [constrained constrainBoundsRect:NSMakeRect(NAN, INFINITY, -1, NAN)]
            .size.width != 0)
        return 23;
    [constrained setBoundsOrigin:NSMakePoint(500, 500)];
    if (constrained.bounds.origin.x != 320 ||
        constrained.bounds.origin.y != 230)
        return 11;
    NSClipView *dragClip = [[NSClipView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 80)];
    dragClip.documentView = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 300, 200)];
    NSEvent *outsideDrag = [[NSEvent alloc]
        initPearsWithType:NSEventTypeLeftMouseDragged keyCode:0
        location:NSMakePoint(110, -10) button:0 deltaX:0 deltaY:0 precise:NO
        modifierFlags:0];
    if (![dragClip autoscroll:outsideDrag] ||
        dragClip.bounds.origin.x != 5 || dragClip.bounds.origin.y != -5)
        return 21;
    [dragClip _setDocumentViewAlignment:1];
    NSPoint dragBeforeEdge = dragClip.bounds.origin;
    if ([dragClip autoscroll:outsideDrag] ||
        dragClip.bounds.origin.x != dragBeforeEdge.x ||
        dragClip.bounds.origin.y != dragBeforeEdge.y)
        return 22;
    NSClipView *rectClip = [[NSClipView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 80)];
    rectClip.documentView = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 300, 200)];
    rectClip.contentInsets = (NSEdgeInsets){ 5, 6, 7, 8 };
    if ([rectClip scrollRectToVisible:NSMakeRect(20, 20, 10, 10)] ||
        ![rectClip scrollRectToVisible:NSMakeRect(120, 90, 10, 10)] ||
        rectClip.bounds.origin.x != 38 || rectClip.bounds.origin.y != 25 ||
        [rectClip scrollRectToVisible:NSMakeRect(125, 95, 5, 5)] ||
        [rectClip scrollRectToVisible:NSMakeRect(NAN, 0, 1, 1)])
        return 20;
    NSClipView *pinned = [[NSClipView alloc]
        initWithFrame:NSMakeRect(0, 0, 400, 300)];
    pinned.documentView = [[NSView alloc]
        initWithFrame:NSMakeRect(20, 30, 100, 80)];
    [pinned _pinDocRect];
    if (pinned.documentRect.origin.x != 20 ||
        pinned.documentRect.origin.y != 30 ||
        pinned.documentRect.size.width != 400 ||
        pinned.documentRect.size.height != 300)
        return 17;
    [pinned setBoundsOrigin:NSMakePoint(50, 60)];
    [pinned _pinDocRect];
    if (pinned.documentRect.origin.x != 50 ||
        pinned.documentRect.origin.y != 60 ||
        pinned.documentRect.size.width != 70 ||
        pinned.documentRect.size.height != 50)
        return 18;

    // A document already owned by another parent must be transferred, and
    // replacing it must leave exactly the new document as the clip's child.
    NSView *container = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 400, 300)];
    NSView *transferred = [[NSView alloc]
        initWithFrame:NSMakeRect(10, 20, 240, 160)];
    [container addSubview:transferred];
    NSClipView *ownershipClip = [[NSClipView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 80)];
    ownershipClip.documentView = transferred;
    if (transferred.superview != ownershipClip || container.subviews.count != 0 ||
        ownershipClip.documentRect.origin.x != 10 ||
        ownershipClip.documentRect.size.width != 240)
        return 4;
    NSView *replacement = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 160, 120)];
    ownershipClip.documentView = replacement;
    if (transferred.superview != nil || replacement.superview != ownershipClip ||
        ownershipClip.subviews.count != 1)
        return 5;
    [replacement setFrame:NSMakeRect(0, 0, 190, 140)];
    if (ownershipClip.documentRect.size.width != 190 ||
        ownershipClip.contentSize.width != 190)
        return 12;
    [ownershipClip scrollToPoint:NSMakePoint(40, 35)];
    [replacement setFrame:NSMakeRect(12, 18, 190, 140)];
    if (ownershipClip.bounds.origin.x != 52 ||
        ownershipClip.bounds.origin.y != 53 ||
        ownershipClip.documentRect.origin.x != 12 ||
        ownershipClip.documentRect.origin.y != 18)
        return 24;
    [replacement setBounds:NSMakeRect(15, 25, 205, 155)];
    if (ownershipClip.contentSize.width != 205 ||
        ownershipClip.contentSize.height != 155 ||
        ownershipClip.documentVisibleRect.origin.x != 15 ||
        ownershipClip.documentVisibleRect.origin.y != 25)
        return 19;
    ownershipClip.automaticallyCalculatesContentSize = NO;
    ownershipClip.contentSize = NSMakeSize(150, 110);
    [replacement setFrame:NSMakeRect(0, 0, 210, 160)];
    if (ownershipClip.documentRect.size.width != 210 ||
        ownershipClip.contentSize.width != 150)
        return 13;
    [ownershipClip scrollToPoint:NSMakePoint(100, 90)];
    [ownershipClip setFrameSize:NSMakeSize(130, 100)];
    if (ownershipClip.bounds.origin.x != 30 ||
        ownershipClip.bounds.origin.y != 20)
        return 6;

    NSScrollView *scrollView = [[NSScrollView alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 80)];
    [scrollView setDocumentView:[[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 300, 200)]];
    NSMutableString *order = [NSMutableString string];
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    id start = [center addObserverForName:NSScrollViewWillStartLiveScrollNotification
                                    object:scrollView queue:nil
                               usingBlock:^(NSNotification *note) {
        (void)note;
        [order appendString:@"S"];
    }];
    id update = [center addObserverForName:NSScrollViewDidLiveScrollNotification
                                     object:scrollView queue:nil
                                usingBlock:^(NSNotification *note) {
        (void)note;
        [order appendString:@"U"];
    }];
    id end = [center addObserverForName:NSScrollViewDidEndLiveScrollNotification
                                  object:scrollView queue:nil
                             usingBlock:^(NSNotification *note) {
        (void)note;
        [order appendString:@"E"];
    }];
    NSEvent *wheel = [[NSEvent alloc]
        initPearsWithType:NSEventTypeScrollWheel keyCode:0 location:NSZeroPoint
        button:0 deltaX:1 deltaY:2 precise:YES modifierFlags:0];
    [wheel pearsSetPhase:NSEventPhaseBegan momentumPhase:NSEventPhaseNone];
    [scrollView.contentView scrollWheel:wheel];
    [wheel pearsSetPhase:NSEventPhaseEnded momentumPhase:NSEventPhaseBegan];
    [scrollView.contentView scrollWheel:wheel];
    [wheel pearsSetPhase:NSEventPhaseNone momentumPhase:NSEventPhaseChanged];
    [scrollView.contentView scrollWheel:wheel];
    [wheel pearsSetPhase:NSEventPhaseNone momentumPhase:NSEventPhaseEnded];
    [scrollView.contentView scrollWheel:wheel];
    [center removeObserver:start];
    [center removeObserver:update];
    [center removeObserver:end];
    return [order isEqualToString:@"SUUUE"] &&
           scrollView.contentView.bounds.origin.x == 4 &&
           scrollView.contentView.bounds.origin.y == 8 ? 0 : 3;
}
