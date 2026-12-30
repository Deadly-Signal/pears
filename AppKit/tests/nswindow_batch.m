// SPDX-License-Identifier: MIT
// Exercise NSWindow and NSWindowController state that does not require a guest.
#import <AppKit/NSWindow.h>
#import <AppKit/NSWindowController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@interface BatchWindow : NSWindow
@property NSRect fixtureFrame;
@property NSUInteger frameSetCount;
@property BOOL lastDisplay;
@end

@implementation BatchWindow
- (NSRect)frame { return self.fixtureFrame; }
- (void)setFrame:(NSRect)frame display:(BOOL)display
{
    self.fixtureFrame = frame;
    self.frameSetCount++;
    self.lastDisplay = display;
}
@end

@interface BatchSegue : NSObject
@property NSUInteger performCount;
- (void)perform;
@end

@implementation BatchSegue
- (void)perform { self.performCount++; }
@end

@interface BatchStoryboard : NSObject
@property (nonatomic, strong) BatchSegue *segue;
- (id)segueWithIdentifier:(NSString *)identifier sender:(id)sender;
@end

@implementation BatchStoryboard
- (id)segueWithIdentifier:(NSString *)identifier sender:(id)sender
{
    (void)sender;
    return [identifier isEqualToString:@"open"] ? self.segue : nil;
}
@end

@interface BatchController : NSWindowController
@property (nonatomic, strong) BatchStoryboard *fixtureStoryboard;
@property NSUInteger prepareCount;
- (BatchStoryboard *)storyboard;
@end

@implementation BatchController
- (BatchStoryboard *)storyboard { return self.fixtureStoryboard; }
- (void)prepareForSegue:(id)segue sender:(id)sender
{
    (void)sender;
    if (segue == self.fixtureStoryboard.segue)
        self.prepareCount++;
}
@end

int main(void)
{
    BatchWindow *window = [[BatchWindow alloc] init];
    window.fixtureFrame = NSMakeRect(10.0, 20.0, 300.0, 200.0);
    [window setFrame:NSMakeRect(30.0, 40.0, 500.0, 400.0)
              display:NO animate:YES];
    BOOL frameAnimationFallsBackToFinalGeometry =
        NSEqualRects(window.frame, NSMakeRect(30.0, 40.0, 500.0, 400.0)) &&
        window.frameSetCount == 1 && !window.lastDisplay;
    window.level = 12;
    BOOL requestedLevelRoundTrips = window.level == 12;

    BatchSegue *segue = [[BatchSegue alloc] init];
    BatchStoryboard *storyboard = [[BatchStoryboard alloc] init];
    storyboard.segue = segue;
    BatchController *controller =
        [[BatchController alloc] initWithWindow:window];
    controller.fixtureStoryboard = storyboard;
    [controller performSegueWithIdentifier:@"open" sender:window];
    BOOL segueLifecycleRuns = controller.prepareCount == 1 &&
        segue.performCount == 1;
    [controller performSegueWithIdentifier:@"missing" sender:window];
    BOOL missingSegueIsIgnored = controller.prepareCount == 1 &&
        segue.performCount == 1;
    return frameAnimationFallsBackToFinalGeometry && requestedLevelRoundTrips &&
        segueLifecycleRuns && missingSegueIsIgnored ? 0 : 1;
}
