// SPDX-License-Identifier: MIT
// Exercise the bounded in-memory window-controller model.
#import <AppKit/NSWindowController.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSViewController.h>

int main(void)
{
    NSWindowController *controller =
        [[NSWindowController alloc] initWithWindow:nil];
    if (controller == nil || controller.isWindowLoaded ||
        controller.windowIfLoaded != nil)
        return 1;

    NSViewController *content = [[NSViewController alloc] init];
    controller.contentViewController = content;
    NSWindow *window = controller.window;
    if (window == nil || !controller.isWindowLoaded ||
        window.contentView != content.view)
        return 2;

    NSWindow *replacement =
        [[NSWindow alloc] initWithContentRect:NSZeroRect
            styleMask:0 backing:0 defer:NO];
    controller.window = replacement;
    if (controller.windowIfLoaded != replacement ||
        replacement.contentView != content.view)
        return 3;

    controller.windowFrameAutosaveName = @"Main";
    controller.shouldCascadeWindows = NO;
    return [controller.windowFrameAutosaveName isEqualToString:@"Main"] &&
        !controller.shouldCascadeWindows ? 0 : 4;
}
