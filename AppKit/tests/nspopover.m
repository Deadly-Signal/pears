// SPDX-License-Identifier: MIT
// Bounded anchor, configuration, and logical presentation-state fixture.
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>

int main(void)
{
    NSPopover *popover = [[NSPopover alloc] init];
    NSView *anchor = [[NSView alloc] initWithFrame:NSMakeRect(10, 20, 80, 30)];
    NSViewController *controller =
        [[NSViewController alloc] initWithNibName:nil bundle:nil];
    controller.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 180, 90)];
    popover.contentViewController = controller;
    NSSize controllerSize = popover.contentSize;
    if (controllerSize.width != 180 || controllerSize.height != 90) return 1;
    popover.contentSize = NSMakeSize(240, 160);
    NSSize resizedView = controller.view.frame.size;
    if (resizedView.width != 240 || resizedView.height != 160) return 1;
    NSRect rect = NSMakeRect(2, 3, 40, 12);
    popover.behavior = 1;
    popover.animates = NO;
    [popover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    NSRect actual = popover.positioningRect;
    NSSize size = popover.contentSize;
    BOOL ok = popover.positioningView == anchor &&
              actual.origin.x == rect.origin.x &&
              actual.origin.y == rect.origin.y &&
              actual.size.width == rect.size.width &&
              actual.size.height == rect.size.height &&
              size.width == 240 && size.height == 160 &&
              popover.anchorEdge == 2 && popover.behavior == 1 &&
              !popover.animates && popover.isShown;
    [popover close];
    if (!ok || popover.isShown) return 1;
    [popover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    if (!popover.isShown) return 1;
    [popover close];
    [popover close];
    return popover.isShown ? 1 : 0;
}
