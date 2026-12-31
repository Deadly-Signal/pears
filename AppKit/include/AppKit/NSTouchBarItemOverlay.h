// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSTouchBar.h>
@class NSTouchBarItemOverlayOptions, NSTouchBarView;
@interface NSTouchBarItemOverlay : NSObject {
@private
    NSTouchBarItem *_weakItem, *_strongItem;
    NSTouchBar *_overlayTouchBar, *_popoverTouchBar;
    id _functionRow, _viewController, _containerView, _closeButton, _colorView;
    NSTouchBarItemOverlayOptions *_options;
    id _closeButtonHandler;
    unsigned int _showsCloseButtonForOverlay:1, _showsControlStripForOverlay:1, _preventUserDismissalForOverlay:1, _listeningForAppDeactivation:1, _listeningForItemInvisible:1, _trackingTouches:1;
}
@property (readonly, weak) NSTouchBarItem *item;
@property (retain) NSTouchBar *popoverTouchBar;
@property (retain) NSTouchBar *overlayTouchBar;
@property signed char showsCloseButtonForOverlay;
@property signed char preventUserDismissalForOverlay;
@property signed char showsControlStripForOverlay;
@property (copy) id closeButtonHandler;
@property (readonly) NSTouchBarView *touchBarView;
@property (readonly, getter=isTrackingTouches) signed char trackingTouches;
@property (readonly, copy) NSTouchBarItemOverlayOptions *currentRecommendedOptions;
- (instancetype)initWithItem:(NSTouchBarItem *)item;
- (void)show;
- (void)showWithOptions:(NSTouchBarItemOverlayOptions *)options;
- (void)hide;
- (void)closeButtonPressed;
@end
