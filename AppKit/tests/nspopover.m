// SPDX-License-Identifier: MIT
// Bounded anchor and configuration state fixture; presentation is intentionally untested.
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>

int main(void)
{
    NSPopover *popover = [[NSPopover alloc] init];
    NSView *anchor = [[NSView alloc] initWithFrame:NSMakeRect(10, 20, 80, 30)];
    NSRect rect = NSMakeRect(2, 3, 40, 12);
    popover.contentSize = NSMakeSize(240, 160);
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
              !popover.animates && !popover.isShown;
    [popover close];
    return ok ? 0 : 1;
}
