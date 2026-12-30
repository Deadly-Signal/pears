// SPDX-License-Identifier: MIT
// Bounded anchor, configuration, and logical presentation-state fixture.
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSWindow.h>

@interface NSPopover (TransientBehaviorFixture)
- (long long)_registeredTransientBehavior;
- (long long)_transientBehavior;
@end

@interface PopoverDelegateFixture : NSObject <NSPopoverDelegate>
@property (nonatomic) BOOL permitsClose;
@property (nonatomic) unsigned int willShowCount;
@property (nonatomic) unsigned int didShowCount;
@property (nonatomic) unsigned int shouldCloseCount;
@property (nonatomic) unsigned int willCloseCount;
@property (nonatomic) unsigned int didCloseCount;
@property (nonatomic) BOOL permitsDetach;
@property (nonatomic) unsigned int shouldDetachCount;
@property (nonatomic) unsigned int didDetachCount;
@property (nonatomic, strong) NSWindow *detachedWindow;
@property (nonatomic) BOOL reenterOnWillShow;
@property (nonatomic) BOOL closeOnWillShow;
@property (nonatomic) BOOL closeOnShouldDetach;
@property (nonatomic) BOOL closeOnDetachableWindow;
@property (nonatomic, strong) NSView *reentryAnchor;
@end

@implementation PopoverDelegateFixture
- (void)popoverWillShow:(NSPopover *)popover
{
    self.willShowCount++;
    if (self.reenterOnWillShow) {
        self.reenterOnWillShow = NO;
        [popover showRelativeToRect:NSMakeRect(4, 5, 6, 7)
                              ofView:self.reentryAnchor
                       preferredEdge:3];
    }
    if (self.closeOnWillShow) {
        self.closeOnWillShow = NO;
        [popover close];
    }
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
- (BOOL)popoverShouldDetach:(NSPopover *)popover
{
    self.shouldDetachCount++;
    if (self.closeOnShouldDetach) {
        self.closeOnShouldDetach = NO;
        [popover close];
    }
    return self.permitsDetach;
}
- (void)popoverDidDetach:(NSPopover *)popover
{
    (void)popover;
    self.didDetachCount++;
}
- (NSWindow *)detachableWindowForPopover:(NSPopover *)popover
{
    if (self.closeOnDetachableWindow) {
        self.closeOnDetachableWindow = NO;
        [popover close];
    }
    return self.detachedWindow;
}
@end

int main(void)
{
    NSPopover *popover = [[NSPopover alloc] init];
    NSView *anchor = [[NSView alloc] initWithFrame:NSMakeRect(10, 20, 80, 30)];
    NSView *secondAnchor = [[NSView alloc] initWithFrame:NSMakeRect(30, 40, 20, 10)];
    NSViewController *controller =
        [[NSViewController alloc] initWithNibName:nil bundle:nil];
    controller.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 180, 90)];
    popover.contentViewController = controller;
    NSSize controllerSize = popover.contentSize;
    if (controllerSize.width != 180 || controllerSize.height != 90) return 1;
    NSViewController *replacementController =
        [[NSViewController alloc] initWithNibName:nil bundle:nil];
    replacementController.view =
        [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 120, 70)];
    popover.contentViewController = replacementController;
    NSSize replacementSize = popover.contentSize;
    if (replacementSize.width != 120 || replacementSize.height != 70) return 1;
    NSViewController *emptyController =
        [[NSViewController alloc] initWithNibName:nil bundle:nil];
    popover.contentViewController = emptyController;
    NSSize retainedSize = popover.contentSize;
    if (retainedSize.width != 120 || retainedSize.height != 70) return 1;
    popover.contentViewController = controller;
    popover.contentSize = NSMakeSize(240, 160);
    NSSize resizedView = controller.view.frame.size;
    if (resizedView.width != 240 || resizedView.height != 160) return 1;
    popover.contentSize = NSMakeSize(-1, 80);
    NSSize afterInvalidSize = popover.contentSize;
    NSSize viewAfterInvalidSize = controller.view.frame.size;
    if (afterInvalidSize.width != 240 || afterInvalidSize.height != 160 ||
        viewAfterInvalidSize.width != 240 || viewAfterInvalidSize.height != 160)
        return 1;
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
    popover.positioningView = secondAnchor;
    if (popover.positioningView != secondAnchor) return 1;
    popover.positioningView = anchor;
    popover.positioningRect = anchor.bounds;
    [anchor setFrameSize:NSMakeSize(96, 42)];
    NSRect followsBounds = popover.positioningRect;
    if (followsBounds.size.width != 96 || followsBounds.size.height != 42)
        return 1;
    popover.positioningRect = NSMakeRect(1, 2, 3, 4);
    popover.positioningRect = NSMakeRect(0, 0, -1, 4);
    NSRect retainedValidRect = popover.positioningRect;
    if (retainedValidRect.origin.x != 1 || retainedValidRect.size.width != 3)
        return 1;
    [popover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    popover.positioningRect = anchor.bounds;
    if (popover.positioningRect.origin.x != anchor.bounds.origin.x ||
        popover.positioningRect.origin.y != anchor.bounds.origin.y ||
        popover.positioningRect.size.width != anchor.bounds.size.width ||
        popover.positioningRect.size.height != anchor.bounds.size.height)
        return 1;
    popover.positioningRect = rect;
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
    if (popover.isShown || popover.positioningView != nil ||
        popover.positioningWindow != nil ||
        popover.positioningRect.origin.x != 0 ||
        popover.positioningRect.origin.y != 0 ||
        popover.positioningRect.size.width != 0 ||
        popover.positioningRect.size.height != 0 ||
        delegate.willShowCount != 1 ||
        delegate.didShowCount != 1 || delegate.shouldCloseCount != 2 ||
        delegate.willCloseCount != 1 || delegate.didCloseCount != 1)
        return 1;
    [popover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    if ([popover _registeredTransientBehavior] != NSPopoverBehaviorTransient ||
        [popover _transientBehavior] != NSPopoverBehaviorTransient)
        return 1;
    popover.behavior = NSPopoverBehaviorSemitransient;
    if ([popover _registeredTransientBehavior] != NSPopoverBehaviorSemitransient ||
        [popover _transientBehavior] != NSPopoverBehaviorSemitransient)
        return 1;
    popover.behavior = NSPopoverBehaviorTransient;
    [popover showRelativeToRect:NSMakeRect(5, 6, 7, 8)
                          ofView:anchor
                   preferredEdge:3];
    if (delegate.willShowCount != 2 || delegate.didShowCount != 2 ||
        popover.positioningRect.origin.x != 5 || popover.anchorEdge != 3)
        return 1;
    if (!popover.isShown || delegate.willShowCount != 2 ||
        delegate.didShowCount != 2)
        return 1;
    delegate.permitsDetach = YES;
    [popover detach];
    if (popover.isDetached || delegate.shouldDetachCount != 1 ||
        delegate.didDetachCount != 0)
        return 1;
    delegate.detachedWindow = [[NSWindow alloc] init];
    [popover detach];
    if (!popover.isDetached || !popover.isShown ||
        delegate.shouldDetachCount != 2 || delegate.didDetachCount != 1)
        return 1;
    [popover detach];
    if (delegate.shouldDetachCount != 2 || delegate.didDetachCount != 1)
        return 1;
    [popover close];
    [popover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    delegate.closeOnShouldDetach = YES;
    [popover detach];
    if (popover.isShown || popover.isDetached ||
        delegate.shouldDetachCount != 3 || delegate.didDetachCount != 1)
        return 1;
    [popover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    delegate.closeOnDetachableWindow = YES;
    [popover detach];
    if (popover.isShown || popover.isDetached ||
        delegate.shouldDetachCount != 4 || delegate.didDetachCount != 1)
        return 1;
    [popover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    if (delegate.willShowCount != 6 || delegate.didShowCount != 6)
        return 1;
    [popover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    if (popover.isDetached || !popover.isShown ||
        delegate.willShowCount != 6 || delegate.didShowCount != 6)
        return 1;
    [popover close];
    [popover close];
    if (popover.isShown || delegate.shouldCloseCount != 6 ||
        delegate.willCloseCount != 5 || delegate.didCloseCount != 5)
        return 1;
    if ([popover _registeredTransientBehavior] !=
            NSPopoverBehaviorApplicationDefined ||
        [popover _transientBehavior] != NSPopoverBehaviorApplicationDefined)
        return 1;

    NSPopover *reentrantPopover = [[NSPopover alloc] init];
    PopoverDelegateFixture *reentrantDelegate =
        [[PopoverDelegateFixture alloc] init];
    reentrantDelegate.reentryAnchor = anchor;
    reentrantDelegate.reenterOnWillShow = YES;
    reentrantPopover.delegate = reentrantDelegate;
    [reentrantPopover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    if (!reentrantPopover.isShown || reentrantDelegate.willShowCount != 1 ||
        reentrantDelegate.didShowCount != 1 ||
        reentrantPopover.positioningRect.origin.x != 4 ||
        reentrantPopover.anchorEdge != 3)
        return 1;

    reentrantDelegate.closeOnWillShow = YES;
    reentrantDelegate.permitsClose = YES;
    [reentrantPopover close];
    [reentrantPopover showRelativeToRect:rect ofView:anchor preferredEdge:2];
    return reentrantPopover.isShown || reentrantDelegate.willShowCount != 2 ||
                   reentrantDelegate.didShowCount != 1 ||
                   reentrantDelegate.willCloseCount != 1 ||
                   reentrantDelegate.didCloseCount != 1
               ? 1
               : 0;
}
