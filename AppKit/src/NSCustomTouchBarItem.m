// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <AppKit/NSViewController.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PBPaletteView, PBPreviewView, PBPaletteWidth, PBPaletteHeight;
@implementation NSCustomTouchBarItem
- (NSView *)view { return _view ?: _viewController.view; }
- (void)setView:(NSView *)v { _view = v; }
- (NSViewController *)viewController { return _viewController; }
- (void)setViewController:(NSViewController *)v { _viewController = v; }
- (NSString *)customizationLabel { return _customizationLabel ?: self.identifier; }
- (void)setCustomizationLabel:(NSString *)v { _customizationLabel = [v copy]; }
- (NSView *)viewForCustomizationPalette { return objc_getAssociatedObject(self, &PBPaletteView); }
- (void)setViewForCustomizationPalette:(NSView *)v { objc_setAssociatedObject(self, &PBPaletteView, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSView *)viewForCustomizationPreview { return objc_getAssociatedObject(self, &PBPreviewView); }
- (void)setViewForCustomizationPreview:(NSView *)v { objc_setAssociatedObject(self, &PBPreviewView, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSSize)preferredSizeForCustomizationPalette {
    NSNumber *width = objc_getAssociatedObject(self, &PBPaletteWidth);
    NSNumber *height = objc_getAssociatedObject(self, &PBPaletteHeight);
    return NSMakeSize([width doubleValue], [height doubleValue]);
}
- (void)setPreferredSizeForCustomizationPalette:(NSSize)v {
    objc_setAssociatedObject(self, &PBPaletteWidth, @(v.width), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PBPaletteHeight, @(v.height), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (long long)preferredPopoverTransposerPriority { return _preferredPopoverTransposerPriority; }
- (void)setPreferredPopoverTransposerPriority:(long long)v { _preferredPopoverTransposerPriority = v; }
- (Class)preferredPopoverTransposerClass { return _preferredPopoverTransposerClass; }
- (void)setPreferredPopoverTransposerClass:(Class)v { _preferredPopoverTransposerClass = v; }
- (double)preferredZOrder { return _preferredZOrder; }
- (void)setPreferredZOrder:(double)v { _preferredZOrder = v; }
@end
