// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSNumber.h>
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
- (NSView *)makeViewForCustomization { return self.view; }
- (NSView *)makeViewForCustomizationPalette { return self.view; }
- (NSView *)makeViewForCustomizationPreview { return self.view; }
@end
