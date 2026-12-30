// SPDX-License-Identifier: MIT
#import <AppKit/NSClipView.h>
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

    clip.contentSize = NSMakeSize(320, 180);
    [clip scrollToPoint:NSMakePoint(500, 500)];
    NSPoint origin = clip.bounds.origin;
    [clip scrollToPoint:NSMakePoint(NAN, INFINITY)];
    if (origin.x != 227 || origin.y != 104 || clip.bounds.origin.x != origin.x ||
        clip.bounds.origin.y != origin.y)
        return 2;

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
