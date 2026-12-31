// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSNumber.h>
#import <float.h>
#import <objc/runtime.h>
@implementation NSTouchBarItem
- (instancetype)initWithIdentifier:(NSString *)identifier {
    if ((self = [super init])) _identifier = [identifier copy];
    return self;
}
- (NSString *)identifier { return _identifier; }
- (float)visibilityPriority { return _visibilityPriority; }
- (void)setVisibilityPriority:(float)value { _visibilityPriority = value; }
- (BOOL)isVisible { return _visibilityCount > 0; }
- (NSView *)view { return nil; }
- (NSViewController *)viewController { return nil; }
- (NSString *)customizationLabel { return _identifier; }
- (NSSize)preferredSizeForCustomizationPalette { return NSZeroSize; }
- (long long)preferredPopoverTransposerPriority { return 0; }
- (Class)preferredPopoverTransposerClass { return Nil; }
- (double)preferredZOrder { return 0.0; }
- (NSSize)fallbackItemSizeForCustomization { return NSZeroSize; }
- (NSSize)_contentClippingSize { return self.view != nil ? self.view.fittingSize : NSZeroSize; }
- (BOOL)_requiresTrueCenterLayout { return _requiresTrueCenterLayout != 0; }
- (void)_setRequiresTrueCenterLayout:(BOOL)value { _requiresTrueCenterLayout = value; }
- (unsigned long long)itemPosition { return 0; }
- (void)setPriority:(float)priority { self.visibilityPriority = priority; }
- (float)priority { return self.visibilityPriority; }
- (void)_itemViewMinSize:(NSSize *)minSize maxSize:(NSSize *)maxSize {
    // TODO: Match Tahoe's constraint-based intrinsic min/max sizing behavior.
    NSSize preferred = self.view != nil ? self.view.fittingSize : NSZeroSize;
    if (minSize != NULL) *minSize = NSZeroSize;
    if (maxSize != NULL) *maxSize = NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX);
    (void)preferred;
}
- (void)_itemViewMinSize:(NSSize *)minSize maxSize:(NSSize *)maxSize preferredSize:(NSSize *)preferredSize {
    // TODO: Match Tahoe's compression and stretching rules for hosted views.
    NSSize preferred = self.view != nil ? self.view.fittingSize : NSZeroSize;
    if (minSize != NULL) *minSize = NSZeroSize;
    if (maxSize != NULL) *maxSize = NSMakeSize(CGFLOAT_MAX, CGFLOAT_MAX);
    if (preferredSize != NULL) *preferredSize = preferred;
}
- (void)_itemViewMinSize:(NSSize *)minSize maxSize:(NSSize *)maxSize preferredSize:(NSSize *)preferredSize stretchesContent:(BOOL)stretchesContent {
    // TODO: Honor stretchesContent when the item layout wrapper is implemented.
    [self _itemViewMinSize:minSize maxSize:maxSize preferredSize:preferredSize];
    (void)stretchesContent;
}
- (NSView *)makeViewForCustomization { return self.view; }
- (NSView *)makeViewForCustomizationPalette { return self.view; }
- (NSView *)makeViewForCustomizationPreview { return self.view; }
@end
