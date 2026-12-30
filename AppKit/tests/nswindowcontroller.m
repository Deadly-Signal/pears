// SPDX-License-Identifier: MIT
// Exercise the bounded in-memory window-controller model.
#import <AppKit/NSWindowController.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSViewController.h>

@interface CountingWindowController : NSWindowController {
    unsigned int _loadAttempts;
    unsigned int _willLoadCalls;
    unsigned int _didLoadCalls;
    BOOL _recursiveWindowAccessReturnedNil;
}
@property (readonly) unsigned int loadAttempts;
@property (readonly) unsigned int willLoadCalls;
@property (readonly) unsigned int didLoadCalls;
@property (readonly) BOOL recursiveWindowAccessReturnedNil;
- (void)loadWindow;
- (void)windowDidLoad;
@end

@interface CloseProbeWindow : NSWindow
@property unsigned int closeCalls;
@end

@implementation CloseProbeWindow
- (void)close
{
    self.closeCalls++;
}
@end

@implementation CountingWindowController
- (unsigned int)loadAttempts { return _loadAttempts; }
- (unsigned int)willLoadCalls { return _willLoadCalls; }
- (unsigned int)didLoadCalls { return _didLoadCalls; }
- (void)loadWindow
{
    _loadAttempts++;
    [super loadWindow];
}
- (void)windowDidLoad { _didLoadCalls++; }
- (void)windowWillLoad
{
    _willLoadCalls++;
    _recursiveWindowAccessReturnedNil = self.window == nil;
}
@end

int main(void)
{
    CountingWindowController *counting =
        [[CountingWindowController alloc] initWithWindow:nil];
    [counting close];
    if (!counting.isWindowLoaded || counting.loadAttempts != 2 ||
        counting.willLoadCalls != 1 || counting.didLoadCalls != 1)
        return 1;
    NSWindow *loadedOnce = counting.window;
    if (loadedOnce == nil || counting.loadAttempts != 2 ||
        counting.willLoadCalls != 1 || counting.didLoadCalls != 1 ||
        !counting.recursiveWindowAccessReturnedNil ||
        counting.windowIfLoaded != loadedOnce)
        return 2;
    if (counting.window != loadedOnce || counting.loadAttempts != 2 ||
        counting.willLoadCalls != 1 || counting.didLoadCalls != 1)
        return 3;

    NSWindowController *controller =
        [[NSWindowController alloc] initWithWindow:nil];
    if (controller == nil || controller.isWindowLoaded ||
        controller.windowIfLoaded != nil)
        return 4;

    NSViewController *content = [[NSViewController alloc] init];
    controller.contentViewController = content;
    NSWindow *window = controller.window;
    if (window == nil || !controller.isWindowLoaded ||
        window.contentView != content.view)
        return 5;

    NSWindow *replacement =
        [[NSWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    controller.window = replacement;
    if (controller.windowIfLoaded != replacement ||
        replacement.contentView != content.view)
        return 6;

    controller.contentViewController = nil;
    if (replacement.contentView != nil)
        return 7;
    controller.contentViewController = content;
    if (replacement.contentView != content.view)
        return 8;

    CloseProbeWindow *closeProbe =
        [[CloseProbeWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    controller.window = closeProbe;
    [controller close];
    if (closeProbe.closeCalls != 1)
        return 9;

    controller.windowFrameAutosaveName = @"Main";
    controller.shouldCascadeWindows = NO;
    return [controller.windowFrameAutosaveName isEqualToString:@"Main"] &&
        !controller.shouldCascadeWindows ? 0 : 10;
}
