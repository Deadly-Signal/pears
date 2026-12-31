// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemOverlay.h>
#import <AppKit/NSTouchBarItemOverlayOptions.h>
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
    // TODO: Connect the overlay to NSTouchBarViewController and the presentation host.
    return nil;
}
- (signed char)isTrackingTouches { return _trackingTouches; }
- (NSTouchBarItemOverlayOptions *)currentRecommendedOptions { return _options ?: [NSTouchBarItemOverlayOptions standardOptions]; }
- (void)show { [self showWithOptions:[NSTouchBarItemOverlayOptions standardOptions]]; }
- (void)showWithOptions:(NSTouchBarItemOverlayOptions *)options {
    // TODO: Present and animate the overlay after the native Touch Bar host exists.
    _options = options; _strongItem = _weakItem; PBActiveOverlay = self;
}
- (void)hide { if (PBActiveOverlay == self) PBActiveOverlay = nil; _strongItem = nil; _trackingTouches = 0; }
- (void)closeButtonPressed { if (_closeButtonHandler != nil) ((void (^)(void))_closeButtonHandler)(); [self hide]; }
+ (instancetype)activeOverlay { return PBActiveOverlay; }
@end
