// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#import <AppKit/NSDraggingItem.h>
#import <AppKit/NSProgressIndicator.h>
#import <AppKit/NSImage.h>
#import <AppKit/NSPasteboard.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSValue.h>
#import <assert.h>

@interface AnimationDragProbe : NSObject <NSAnimationDelegate>
@property (nonatomic) BOOL ended;
@end

@implementation AnimationDragProbe
- (void)animationDidEnd:(NSAnimation *)animation
{
    (void)animation;
    self.ended = YES;
}
@end

int main(void)
{
    NSAnimation *animation = [[NSAnimation alloc]
        initWithDuration:0.04 animationCurve:NSAnimationLinear];
    animation.animationBlockingMode = NSAnimationNonblocking;
    AnimationDragProbe *probe = [[AnimationDragProbe alloc] init];
    animation.delegate = probe;
    [animation startAnimation];
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:0.5];
    while (animation.isAnimating && [deadline timeIntervalSinceNow] > 0.0)
        [[NSRunLoop currentRunLoop] runMode:NSRunLoopCommonModes
                                 beforeDate:[NSDate dateWithTimeIntervalSinceNow:0.02]];
    assert(probe.ended && animation.currentProgress == 1.0f);

    NSProgressIndicator *indicator =
        [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(0, 0, 100, 12)];
    indicator.indeterminate = YES;
    [indicator startAnimation:nil];
    assert(indicator._isAnimating && !indicator._isEffectivelyHidden);
    [indicator stopAnimation:nil];
    assert(!indicator._isAnimating && indicator._isEffectivelyHidden);

    NSDraggingItem *item = [[NSDraggingItem alloc] initWithPasteboardWriter:nil];
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(20, 10)];
    [item setDraggingFrame:NSMakeRect(2, 3, 40, 30) contents:image];
    NSDictionary *session = [item _snapshotForDraggingSession];
    assert([session[@"imageComponents"] count] == 1);
    [item setDraggingFrame:NSMakeRect(9, 9, 1, 1)];
    NSRect capturedFrame = [(NSValue *)session[@"frame"] rectValue];
    assert(capturedFrame.origin.x == 2.0);
    assert([item _snapshotForDraggingSession] == session);
    [item _endDraggingSession];
    assert([item _snapshotForDraggingSession] != session);
    return 0;
}
