// SPDX-License-Identifier: MIT
#import <AppKit/NSColorPopoverController.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColorWell.h>
#import <AppKit/NSPopover.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char NSColorPopoverShowsPanelKey;

@implementation NSColorPopoverController
- (BOOL)showsColorPanelButton
{
    return [objc_getAssociatedObject(self, &NSColorPopoverShowsPanelKey) boolValue];
}
- (void)setShowsColorPanelButton:(BOOL)value
{
    objc_setAssociatedObject(self, &NSColorPopoverShowsPanelKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSColorWell *)delegate { return _delegate; }
- (void)setDelegate:(NSColorWell *)delegate { _delegate = delegate; }
- (NSPopover *)popover { return _popover; }
- (void)setPopover:(NSPopover *)popover { _popover = popover; }
- (void)matrixColorPicker:(id)picker selectedColor:(NSColor *)color
{
    (void)picker;
    if (color == nil) return;
    _delegate.color = color;
    if (_popover != nil) [_popover close];
}
@end
