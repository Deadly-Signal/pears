// SPDX-License-Identifier: MIT
#import <AppKit/NSDrawer.h>
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>
#import <AppKit/NSViewController.h>
#import <AppKit/NSWindow.h>

@interface NSPopover (BatchWindowAccess)
- (NSWindow *)_popoverWindow;
- (long long)_transientBehavior;
@end

@interface DrawerPopoverDelegate : NSObject <NSDrawerDelegate, NSPopoverDelegate>
@property(nonatomic) NSUInteger drawerOpens;
@property(nonatomic) NSUInteger drawerCloses;
@property(nonatomic) NSUInteger popoverShows;
@property(nonatomic) NSUInteger popoverCloses;
@end

@implementation DrawerPopoverDelegate
- (void)drawerDidOpen:(id)drawer { (void)drawer; self.drawerOpens++; }
- (void)drawerDidClose:(id)drawer { (void)drawer; self.drawerCloses++; }
- (void)popoverDidShow:(NSPopover *)popover { (void)popover; self.popoverShows++; }
- (void)popoverDidClose:(NSPopover *)popover { (void)popover; self.popoverCloses++; }
@end

int main(void)
{
    NSWindow *parent = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(80, 90, 420, 320)
                  styleMask:0 backing:NSBackingStoreBuffered defer:NO];
    NSView *root = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 420, 320)];
    parent.contentView = root;
    DrawerPopoverDelegate *delegate = [[DrawerPopoverDelegate alloc] init];

    NSDrawer *drawer = [[NSDrawer alloc]
        initWithContentSize:NSMakeSize(100, 70) preferredEdge:NSDrawerMaxX];
    drawer.parentWindow = parent;
    drawer.contentView = [[NSView alloc] initWithFrame:NSZeroRect];
    drawer.delegate = delegate;
    [drawer open];
    if (!drawer.isOpen || drawer.parentWindow != parent ||
        drawer.contentView.window == nil || delegate.drawerOpens != 1)
        return 1;
    [drawer close];
    if (drawer.state != NSDrawerClosedState || drawer.contentView.window != nil ||
        delegate.drawerCloses != 1)
        return 2;

    NSView *anchor = [[NSView alloc] initWithFrame:NSMakeRect(20, 25, 30, 20)];
    [root addSubview:anchor];
    NSPopover *popover = [[NSPopover alloc] init];
    NSViewController *first = [[NSViewController alloc] initWithNibName:nil bundle:nil];
    first.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 140, 80)];
    popover.contentViewController = first;
    popover.positioningView = anchor;
    popover.positioningRect = NSMakeRect(2, 3, 8, 9);
    popover.delegate = delegate;
    popover.animates = NO;
    [popover showRelativeToRect:popover.positioningRect ofView:anchor preferredEdge:3];
    NSWindow *popoverWindow = [popover _popoverWindow];
    if (!popover.isShown || popoverWindow.contentView != first.view ||
        !popoverWindow.isVisible || delegate.popoverShows != 1)
        return 3;

    NSViewController *second = [[NSViewController alloc] initWithNibName:nil bundle:nil];
    second.view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 180, 100)];
    popover.contentViewController = second;
    if (popoverWindow.contentView != second.view)
        return 4;
    popover.behavior = NSPopoverBehaviorTransient;
    if (popover._transientBehavior != NSPopoverBehaviorTransient)
        return 5;
    [popover close];
    if (popover.isShown || popoverWindow.isVisible || delegate.popoverCloses != 1)
        return 6;
    return 0;
}
