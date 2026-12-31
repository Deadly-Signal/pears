// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PBPopoverCustom, PBPopoverCollapsedView, PBPopoverCollapsedImage, PBPopoverCollapsedLabel, PBPopoverPresented, PBPopoverHandler;
@implementation NSPopoverTouchBarItem
- (NSTouchBar *)popoverTouchBar { return _popoverTouchBar; }
- (void)setPopoverTouchBar:(NSTouchBar *)v { _popoverTouchBar = v; }
- (NSTouchBar *)pressAndHoldTouchBar { return _pressAndHoldTouchBar; }
- (void)setPressAndHoldTouchBar:(NSTouchBar *)v { _pressAndHoldTouchBar = v; }
- (NSString *)customizationLabel { return objc_getAssociatedObject(self, &PBPopoverCustom) ?: self.identifier; }
- (void)setCustomizationLabel:(NSString *)v { objc_setAssociatedObject(self, &PBPopoverCustom, [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSView *)collapsedRepresentation { return objc_getAssociatedObject(self, &PBPopoverCollapsedView); }
- (void)setCollapsedRepresentation:(NSView *)v { objc_setAssociatedObject(self, &PBPopoverCollapsedView, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSImage *)collapsedRepresentationImage { return objc_getAssociatedObject(self, &PBPopoverCollapsedImage); }
- (void)setCollapsedRepresentationImage:(NSImage *)v { objc_setAssociatedObject(self, &PBPopoverCollapsedImage, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSString *)collapsedRepresentationLabel { return objc_getAssociatedObject(self, &PBPopoverCollapsedLabel); }
- (void)setCollapsedRepresentationLabel:(NSString *)v { objc_setAssociatedObject(self, &PBPopoverCollapsedLabel, [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)showsCloseButton { return _showsCloseButton; }
- (void)setShowsCloseButton:(BOOL)v { _showsCloseButton = v; }
- (BOOL)isPresented { return [objc_getAssociatedObject(self, &PBPopoverPresented) boolValue]; }
- (id)closeButtonHandler { return objc_getAssociatedObject(self, &PBPopoverHandler); }
- (void)setCloseButtonHandler:(id)v { objc_setAssociatedObject(self, &PBPopoverHandler, v, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (void)showPopover:(id)sender {
    (void)sender;
    // Presentation requires the system Touch Bar host; only report a logical
    // presentation when a content bar has been configured.
    if (_popoverTouchBar != nil)
        objc_setAssociatedObject(self, &PBPopoverPresented, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)dismissPopover:(id)sender { (void)sender; objc_setAssociatedObject(self, &PBPopoverPresented, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSView *)view { return self.collapsedRepresentation; }
@end
