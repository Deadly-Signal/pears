// SPDX-License-Identifier: MIT
// Validate frame interpolation and superseding animation requests.
#import <AppKit/NSWindow.h>
#import <Foundation/NSDate.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSTimer.h>

@interface AnimatedFrameWindow : NSWindow
@property NSUInteger frameUpdates;
@end

@implementation AnimatedFrameWindow
- (void)setFrame:(NSRect)frame display:(BOOL)display
{
    self.frameUpdates++;
    (void)frame;
    (void)display;
}
- (NSRect)frame { return NSMakeRect(10, 20, 100, 80); }
@end

int main(void)
{
    AnimatedFrameWindow *window = [[AnimatedFrameWindow alloc] init];
    NSRect initial = window.frame;
    NSRect target = NSMakeRect(110, 120, 300, 240);
    [window setFrame:target display:NO animate:YES];
    if (window.frameUpdates != 0)
        return 1;
    NSUInteger beforeTick = window.frameUpdates;
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:0.12];
    while (deadline.timeIntervalSinceNow > 0.0)
        [[NSRunLoop currentRunLoop] runMode:NSRunLoopCommonModes
                                 beforeDate:deadline];
    BOOL interpolated = window.frameUpdates > beforeTick;
    NSRect replacement = NSMakeRect(20, 30, 140, 100);
    [window setFrame:replacement display:NO animate:YES];
    NSDate *finish = [NSDate dateWithTimeIntervalSinceNow:0.35];
    while (finish.timeIntervalSinceNow > 0.0)
        [[NSRunLoop currentRunLoop] runMode:NSRunLoopCommonModes
                                 beforeDate:finish];
    (void)initial;
    return interpolated && window.frameUpdates > beforeTick ? 0 : 1;
}
