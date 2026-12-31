// SPDX-License-Identifier: MIT
// Presentation, anchoring, and close synchronization fixture.
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSArray.h>

@interface NSView (PopoverChromeFixture)
- (NSUInteger)style;
@end

@interface NSPopover (PresentationFixture)
- (NSWindow *)_popoverWindow;
- (NSUInteger)_popoverStyle;
- (void)_setPopoverStyle:(NSUInteger)style;
@end

int main(void)
{
    NSWindow *parent = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(100, 120, 640, 480)
                  styleMask:0
                    backing:NSBackingStoreBuffered
                      defer:NO];
    NSView *anchor = [[NSView alloc] initWithFrame:NSMakeRect(20, 30, 40, 20)];
    parent.contentView = anchor;
    NSPopover *popover = [[NSPopover alloc] init];
    NSViewController *controller =
        [[NSViewController alloc] initWithNibName:nil bundle:nil];
    controller.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 180, 90)];
    popover.contentViewController = controller;
    [popover _setPopoverStyle:1];
    if ([popover _popoverStyle] != 1)
        return 1;
    popover.animates = NO;
    [popover showRelativeToRect:NSMakeRect(4, 5, 10, 8)
                          ofView:anchor
                   preferredEdge:3];
    NSWindow *window = [popover _popoverWindow];
    if (!popover.isShown || window == nil || !window.isVisible ||
        window.contentView != controller.view)
        return 1;
    if (controller.view.subviews.count != 1 ||
        !controller.view.subviews[0].ignoresMouseEvents ||
        ![controller.view.subviews[0] respondsToSelector:@selector(edge)])
        return 1;
    if (![controller.view.subviews[0] respondsToSelector:@selector(style)] ||
        [(id)controller.view.subviews[0] style] != 1)
        return 1;

    NSRect initialFrame = window.frame;
    popover.positioningRect = NSMakeRect(24, 35, 10, 8);
    NSRect movedFrame = window.frame;
    if (movedFrame.origin.x == initialFrame.origin.x &&
        movedFrame.origin.y == initialFrame.origin.y)
        return 1;

    popover.contentSize = NSMakeSize(220, 110);
    if (window.frame.size.width != 220 || window.frame.size.height != 110)
        return 1;
    [popover close];
    if (popover.isShown || window.isVisible)
        return 1;
    return 0;
}
