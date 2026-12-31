// SPDX-License-Identifier: MIT
#import <AppKit/NSPopoverAnimationController.h>
#import <AppKit/NSPopover.h>
#import <AppKit/NSView.h>

@implementation NSPopoverAnimationController
+ (instancetype)popoverAnimationControllerWithPopover:(NSPopover *)popover
{
    NSPopoverAnimationController *controller = [[self alloc] init];
    controller->_popover = popover;
    controller->_preferredEdge = popover.anchorEdge;
    controller->_anchorView = popover.positioningView;
    controller->_positioningRect = popover.positioningRect;
    return controller;
}
- (NSPopover *)popover { return _popover; }
- (unsigned long long)preferredEdge { return _preferredEdge; }
- (void)setPreferredEdge:(unsigned long long)value { _preferredEdge = value; }
- (NSView *)anchorView { return _anchorView; }
- (void)setAnchorView:(NSView *)view { _anchorView = view; }
- (NSRect)positioningRect { return _positioningRect; }
- (void)setPositioningRect:(NSRect)rect { _positioningRect = rect; }
- (void)recognizerWillBeginAnimation:(id)animation { (void)animation; }
- (void)recognizerDidUpdateAnimation:(id)animation { (void)animation; }
- (void)recognizerDidCompleteAnimation:(id)animation
{
    (void)animation;
    if (_popover != nil && _anchorView != nil)
        [_popover showRelativeToRect:_positioningRect ofView:_anchorView
                      preferredEdge:_preferredEdge];
}
- (void)recognizerDidDismissAnimation:(id)animation
{
    (void)animation;
    [_popover close];
}
- (void)recognizerDidCancelAnimation:(id)animation { (void)animation; }
@end
