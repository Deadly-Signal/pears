// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemOverlay.h>
#import <AppKit/NSTouchBarItemOverlayOptions.h>
#import <AppKit/NSTouchBarViewController.h>
#import <AppKit/NSTouchBarView.h>
#import <AppKit/NSView.h>
#import <objc/runtime.h>
static __weak NSTouchBarItemOverlay *PBActiveOverlay;
@implementation NSTouchBarItemOverlay
- (instancetype)initWithItem:(NSTouchBarItem *)item { if ((self = [super init])) { _weakItem = item; _strongItem = item; } return self; }
- (NSTouchBarItem *)item { return _weakItem; }
- (NSTouchBar *)popoverTouchBar { return _popoverTouchBar; }
- (void)setPopoverTouchBar:(NSTouchBar *)bar { _popoverTouchBar = bar; }
- (NSTouchBar *)overlayTouchBar { return _overlayTouchBar; }
- (void)setOverlayTouchBar:(NSTouchBar *)bar { _overlayTouchBar = bar; }
- (signed char)showsCloseButtonForOverlay { return _showsCloseButtonForOverlay; }
- (void)setShowsCloseButtonForOverlay:(signed char)value { _showsCloseButtonForOverlay = value; }
- (signed char)preventUserDismissalForOverlay { return _preventUserDismissalForOverlay; }
- (void)setPreventUserDismissalForOverlay:(signed char)value { _preventUserDismissalForOverlay = value; }
- (signed char)showsControlStripForOverlay { return _showsControlStripForOverlay; }
- (void)setShowsControlStripForOverlay:(signed char)value { _showsControlStripForOverlay = value; }
- (id)closeButtonHandler { return _closeButtonHandler; }
- (void)setCloseButtonHandler:(id)value { _closeButtonHandler = [value copy]; }
- (NSTouchBarView *)touchBarView {
    return [(NSTouchBarViewController *)_viewController touchBarView];
}
- (signed char)isTrackingTouches { return _trackingTouches; }
- (NSTouchBarItemOverlayOptions *)currentRecommendedOptions { return _options ?: [NSTouchBarItemOverlayOptions standardOptions]; }
- (void)show { [self showWithOptions:[NSTouchBarItemOverlayOptions standardOptions]]; }
- (void)showWithOptions:(NSTouchBarItemOverlayOptions *)options {
    [self hide];
    _options = options ?: [NSTouchBarItemOverlayOptions standardOptions];
    _strongItem = _weakItem;
    if (_strongItem == nil) return;
    NSTouchBar *bar = _options.type == 2 ? (_popoverTouchBar ?: _overlayTouchBar) : (_overlayTouchBar ?: _popoverTouchBar);
    if (bar == nil) return;
    NSTouchBarViewController *controller = [[NSTouchBarViewController alloc] initWithNibName:nil bundle:nil];
    controller.touchBars = @[bar];
    _viewController = controller;
    NSTouchBarView *barView = controller.touchBarView;
    NSView *host = _strongItem.view.superview;
    if (host != nil) {
        NSRect frame = host.bounds;
        if (frame.size.width <= 0.0 || frame.size.height <= 0.0) frame = _strongItem.view.frame;
        barView.frame = frame;
        [host addSubview:barView];
        _containerView = host;
    }
    PBActiveOverlay = self;
}
- (void)hide {
    NSTouchBarView *barView = self.touchBarView;
    if (barView.superview != nil) [barView removeFromSuperview];
    if (PBActiveOverlay == self) PBActiveOverlay = nil;
    _viewController = nil;
    _containerView = nil;
    _strongItem = nil;
    _trackingTouches = 0;
}
- (void)closeButtonPressed { if (_closeButtonHandler != nil) ((void (^)(void))_closeButtonHandler)(); [self hide]; }
+ (instancetype)activeOverlay { return PBActiveOverlay; }
@end
