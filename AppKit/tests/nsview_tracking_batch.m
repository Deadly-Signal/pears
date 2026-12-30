// SPDX-License-Identifier: MIT
// Host fixture for generic NSView tracking registration and lifecycle.
#import <AppKit/NSView.h>
#import <AppKit/NSEvent.h>

@interface NSEvent (PearsTrackingBatchFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode
                        location:(NSPoint)location button:(NSInteger)button;
@end

@interface NSView (PearsTrackingBatchPrivate)
- (void)pearsUpdateTrackingRectsForEvent:(NSEvent *)event;
- (void)pearsExitTrackingRects;
@end

@interface TrackingBatchOwner : NSView
@property (nonatomic) unsigned entered;
@property (nonatomic) unsigned exited;
@end

@implementation TrackingBatchOwner
- (void)mouseEntered:(NSEvent *)event { (void)event; self.entered++; }
- (void)mouseExited:(NSEvent *)event { (void)event; self.exited++; }
@end

int main(void)
{
    TrackingBatchOwner *owner = [[TrackingBatchOwner alloc]
        initWithFrame:NSMakeRect(0, 0, 80, 80)];
    NSView *host = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 200, 200)];
    [host addSubview:owner];
    NSTrackingRectTag tag = [owner addTrackingRect:NSMakeRect(10, 10, 20, 20)
        owner:owner userData:NULL assumeInside:NO];
    NSEvent *enter = [[NSEvent alloc] initPearsWithType:NSEventTypeMouseMoved
        keyCode:0 location:NSMakePoint(15, 15) button:0];
    [owner pearsUpdateTrackingRectsForEvent:enter];
    if (tag <= 0 || owner.entered != 1 || !owner.isMouseInside ||
        ![owner mouse:NSMakePoint(15, 15) inRect:NSMakeRect(10, 10, 20, 20)])
        return 1;
    [owner setFrameOrigin:NSMakePoint(30, 0)];
    if (owner.entered != 1)
        return 1;
    NSEvent *leave = [[NSEvent alloc] initPearsWithType:NSEventTypeMouseMoved
        keyCode:0 location:NSMakePoint(15, 15) button:0];
    [owner pearsUpdateTrackingRectsForEvent:leave];
    if (owner.exited != 1 || owner.isMouseInside)
        return 1;
    [owner removeTrackingRect:tag];
    [owner pearsExitTrackingRects];
    return owner.exited == 1 ? 0 : 1;
}
