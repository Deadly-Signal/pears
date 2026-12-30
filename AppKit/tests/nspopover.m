// SPDX-License-Identifier: MIT
// Bounded anchor, configuration, and logical presentation-state fixture.
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>

@interface PopoverDelegateFixture : NSObject <NSPopoverDelegate>
@property (nonatomic) BOOL permitsClose;
@property (nonatomic) unsigned int willShowCount;
@property (nonatomic) unsigned int didShowCount;
@property (nonatomic) unsigned int shouldCloseCount;
@property (nonatomic) unsigned int willCloseCount;
@property (nonatomic) unsigned int didCloseCount;
@end

@implementation PopoverDelegateFixture
- (void)popoverWillShow:(NSPopover *)popover
{
    (void)popover;
    self.willShowCount++;
}
- (void)popoverDidShow:(NSPopover *)popover
{
    (void)popover;
    self.didShowCount++;
}
- (BOOL)popoverShouldClose:(NSPopover *)popover
{
    (void)popover;
    self.shouldCloseCount++;
    return self.permitsClose;
}
- (void)popoverWillClose:(NSPopover *)popover
{
    (void)popover;
    self.willCloseCount++;
}
- (void)popoverDidClose:(NSPopover *)popover
{
    (void)popover;
    self.didCloseCount++;
}
@end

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
    if (popover.behavior != NSPopoverBehaviorTransient) return 1;
    popover.behavior = NSPopoverBehaviorSemitransient;
    if (popover.behavior != NSPopoverBehaviorSemitransient) return 1;
    popover.behavior = NSPopoverBehaviorApplicationDefined;
    if (popover.behavior != NSPopoverBehaviorApplicationDefined) return 1;
    popover.behavior = 1;
    popover.animates = NO;
    PopoverDelegateFixture *delegate = [[PopoverDelegateFixture alloc] init];
    popover.delegate = delegate;
    [popover showRelativeToRect:rect ofView:nil preferredEdge:2];
    if (popover.isShown || delegate.willShowCount != 0) return 1;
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
    if (!ok || !popover.isShown || delegate.shouldCloseCount != 1 ||
        delegate.willCloseCount != 0 || delegate.didCloseCount != 0)
        return 1;
    delegate.permitsClose = YES;
    [popover close];
    if (popover.isShown || delegate.willShowCount != 1 ||
        delegate.didShowCount != 1 || delegate.shouldCloseCount != 2 ||
        delegate.willCloseCount != 1 || delegate.didCloseCount != 1)
        return 1;
    [popover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    if (!popover.isShown || delegate.willShowCount != 2 ||
        delegate.didShowCount != 2)
        return 1;
    [popover close];
    [popover close];
    return popover.isShown || delegate.shouldCloseCount != 3 ||
                   delegate.willCloseCount != 2 || delegate.didCloseCount != 2
               ? 1
               : 0;
}
