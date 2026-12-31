// SPDX-License-Identifier: MIT
// Keyboard tracking selects and dispatches an enabled segment.
#import <AppKit/NSSegmentedControl.h>
#import <AppKit/NSEvent.h>

@interface NSEvent (PearsSegmentTrackingFixture)
- (instancetype)initPearsWithType:(NSEventType)type keyCode:(unsigned short)keyCode;
@end

@interface SegmentTrackingTarget : NSObject
@property (nonatomic) NSUInteger activationCount;
- (void)activate:(id)sender;
@end

@implementation SegmentTrackingTarget
- (void)activate:(id)sender
{
    (void)sender;
    self.activationCount++;
}
@end

int main(void)
{
    NSSegmentedControl *control = [[NSSegmentedControl alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 24)];
    control.segmentCount = 3;
    control.enabled = YES;
    SegmentTrackingTarget *target = [SegmentTrackingTarget new];
    control.target = target;
    control.action = @selector(activate:);

    NSEvent *keyDown = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
                                                  keyCode:49];
    NSEvent *keyUp = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyUp
                                                keyCode:49];
    [control keyDown:keyDown];
    [control keyUp:keyUp];
    if (control.selectedSegment != 0 || target.activationCount != 1)
        return 1;
    NSEvent *right = [[NSEvent alloc] initPearsWithType:NSEventTypeKeyDown
                                                 keyCode:124];
    [control keyDown:right];
    if (control.selectedSegment != 1 || target.activationCount != 2)
        return 3;
    [control setEnabled:NO forSegment:1];
    control.selectedSegment = 0;
    [control keyDown:keyDown];
    [control keyUp:keyUp];
    if (control.selectedSegment != 0 || target.activationCount != 3)
        return 2;
    return 0;
}
