// SPDX-License-Identifier: MIT
#import <AppKit/NSDrawer.h>
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSWindow.h>

@interface NSPopover (BatchWindowAccess)
- (NSWindow *)_popoverWindow;
- (long long)_registeredTransientBehavior;
@end

@interface PresentationDelegate : NSObject <NSDrawerDelegate, NSPopoverDelegate>
@property(nonatomic) NSUInteger drawerOpened;
@property(nonatomic) NSUInteger drawerClosed;
@property(nonatomic) NSUInteger popoverShown;
@property(nonatomic) NSUInteger popoverClosed;
@end

@implementation PresentationDelegate
- (void)drawerDidOpen:(id)sender { (void)sender; self.drawerOpened++; }
- (void)drawerDidClose:(id)sender { (void)sender; self.drawerClosed++; }
- (void)popoverDidShow:(NSPopover *)sender { (void)sender; self.popoverShown++; }
- (void)popoverDidClose:(NSPopover *)sender { (void)sender; self.popoverClosed++; }
@end

int main(void)
{
    NSWindow *parent = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(20, 30, 400, 300)
                  styleMask:0 backing:NSBackingStoreBuffered defer:NO];
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 400, 300)];
    parent.contentView = root;
    PresentationDelegate *delegate = [[PresentationDelegate alloc] init];

    NSDrawer *drawer = [[NSDrawer alloc]
        initWithContentSize:NSMakeSize(90, 70) preferredEdge:NSDrawerMaxX];
    drawer.parentWindow = parent;
    drawer.contentView = [[NSView alloc] initWithFrame:NSZeroRect];
    drawer.delegate = delegate;
    [drawer open];
    if (!drawer.isOpen || drawer.contentView.window == nil ||
        delegate.drawerOpened != 1)
        return 1;
    [drawer close];
    if (drawer.state != NSDrawerClosedState || drawer.contentView.window != nil ||
        delegate.drawerClosed != 1)
        return 2;

    NSView *anchor = [[NSView alloc] initWithFrame:NSMakeRect(10, 15, 30, 20)];
    [root addSubview:anchor];
    NSPopover *popover = [[NSPopover alloc] init];
    NSViewController *controller = [[NSViewController alloc]
        initWithNibName:nil bundle:nil];
    controller.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 120, 80)];
    popover.contentViewController = controller;
    popover.delegate = delegate;
    popover.animates = NO;
    popover.behavior = NSPopoverBehaviorTransient;
    [popover showRelativeToRect:anchor.bounds ofView:anchor preferredEdge:3];
    NSWindow *popoverWindow = [popover _popoverWindow];
    if (!popover.isShown || popoverWindow.contentView != controller.view ||
        !popoverWindow.isVisible || delegate.popoverShown != 1 ||
        popover._registeredTransientBehavior != NSPopoverBehaviorTransient)
        return 3;
    [popover close];
    if (popover.isShown || popoverWindow.isVisible || delegate.popoverClosed != 1 ||
        popover._registeredTransientBehavior !=
            NSPopoverBehaviorApplicationDefined)
        return 4;
    return 0;
}
