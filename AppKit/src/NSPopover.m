// SPDX-License-Identifier: MIT
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSViewController.h>

enum { NSPopoverShownFlag = 1u << 4, NSPopoverAnimatesFlag = 1u << 0 };

@implementation NSPopover

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _contentSize = NSMakeSize(300.0, 200.0);
        _flags = NSPopoverAnimatesFlag;
    }
    return self;
}

- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (NSView *)positioningView { return _positioningView; }
- (void)setPositioningView:(NSView *)view { _positioningView = view; }
- (NSWindow *)positioningWindow { return _positioningWindow; }
- (void)setPositioningWindow:(NSWindow *)window { _positioningWindow = window; }
- (NSViewController *)contentViewController { return _contentViewController; }
- (void)setContentViewController:(NSViewController *)controller
{
    if (_contentViewController == controller)
        return;

    _contentViewController = controller;
    if (controller != nil && controller.viewIfLoaded != nil) {
        _contentSize = controller.view.frame.size;
    }
}
- (NSPopoverBehavior)behavior { return (NSPopoverBehavior)_behavior; }
- (void)setBehavior:(NSPopoverBehavior)value { _behavior = (long long)value; }
- (BOOL)animates { return (_flags & NSPopoverAnimatesFlag) != 0; }
- (void)setAnimates:(BOOL)value
{
    if (value) _flags |= NSPopoverAnimatesFlag;
    else _flags &= ~NSPopoverAnimatesFlag;
}
- (NSSize)contentSize { return _contentSize; }
- (void)setContentSize:(NSSize)value
{
    _contentSize = value;
    NSView *contentView = _contentViewController.viewIfLoaded;
    if (contentView != nil)
        [contentView setFrameSize:value];
}
- (NSRect)positioningRect { return _positioningRect; }
- (void)setPositioningRect:(NSRect)value { _positioningRect = value; }
- (NSPopoverAnchorEdge)anchorEdge { return _preferredEdge; }
- (void)setAnchorEdge:(NSPopoverAnchorEdge)value { _preferredEdge = value; }
- (BOOL)isShown { return (_flags & NSPopoverShownFlag) != 0; }

- (void)showRelativeToRect:(NSRect)rect
                    ofView:(NSView *)view
             preferredEdge:(NSPopoverAnchorEdge)edge
{
    _positioningRect = rect;
    _positioningView = view;
    _positioningWindow = view.window;
    _preferredEdge = edge;
    if (_contentSize.width <= 0.0 || _contentSize.height <= 0.0)
        _contentSize = NSMakeSize(300.0, 200.0);
    _flags |= NSPopoverShownFlag;
    // TODO: Create/position the transient popover window and animate presentation.
}

- (void)close
{
    _flags &= ~NSPopoverShownFlag;
    // TODO: Dismiss a presented window and run delegate/close callbacks.
}
@end
