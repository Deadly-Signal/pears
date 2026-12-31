// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <AppKit/NSButton.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PBColorTarget, PBColorAction, PBColorTitle, PBColorImage;
@implementation NSColorPickerTouchBarItem
+ (instancetype)colorPickerWithIdentifier:(NSString *)identifier { return [[self alloc] initWithIdentifier:identifier]; }
+ (instancetype)colorPickerWithIdentifier:(NSString *)identifier buttonImage:(NSImage *)image { NSColorPickerTouchBarItem *i = [self colorPickerWithIdentifier:identifier]; objc_setAssociatedObject(i, &PBColorImage, image, OBJC_ASSOCIATION_RETAIN_NONATOMIC); return i; }
+ (instancetype)colorPickerWithIdentifier:(NSString *)identifier buttonTitle:(NSString *)title { NSColorPickerTouchBarItem *i = [self colorPickerWithIdentifier:identifier]; objc_setAssociatedObject(i, &PBColorTitle, [title copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); return i; }
- (NSColor *)color { return _color; }
- (void)setColor:(NSColor *)v { _color = v; }
- (long long)mode { return _mode; }
- (void)setMode:(long long)v { _mode = v; }
- (BOOL)showsAlpha { return _showsAlpha; }
- (void)setShowsAlpha:(BOOL)v { _showsAlpha = v; }
- (NSArray *)allowedColorSpaces { return _allowedColorSpaces; }
- (void)setAllowedColorSpaces:(NSArray *)v { _allowedColorSpaces = [v copy]; }
- (NSString *)customizationLabel { return _customizationLabel ?: self.identifier; }
- (void)setCustomizationLabel:(NSString *)v { _customizationLabel = [v copy]; }
- (id)target { return objc_getAssociatedObject(self, &PBColorTarget); }
- (void)setTarget:(id)v { objc_setAssociatedObject(self, &PBColorTarget, v, OBJC_ASSOCIATION_ASSIGN); }
- (SEL)action { return NSSelectorFromString(objc_getAssociatedObject(self, &PBColorAction)); }
- (void)setAction:(SEL)v { objc_setAssociatedObject(self, &PBColorAction, v ? NSStringFromSelector(v) : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)isEnabled { return _enabled; }
- (void)setEnabled:(BOOL)v { _enabled = v; }
- (NSView *)view {
    if (_view == nil) { NSButton *button = [[NSButton alloc] initWithFrame:NSZeroRect]; button.title = objc_getAssociatedObject(self, &PBColorTitle) ?: @""; button.image = objc_getAssociatedObject(self, &PBColorImage); button.target = self.target; button.action = self.action; button.enabled = self.enabled; _view = button; }
    NSButton *button = (NSButton *)_view;
    button.title = objc_getAssociatedObject(self, &PBColorTitle) ?: @"";
    button.image = objc_getAssociatedObject(self, &PBColorImage);
    button.target = self.target;
    button.action = self.action;
    button.enabled = self.enabled;
    return _view;
}
@end
