// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <AppKit/NSButton.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
@implementation NSButtonTouchBarItem
+ (instancetype)buttonTouchBarItemWithIdentifier:(NSString *)identifier title:(NSString *)title target:(id)target action:(SEL)action {
    NSButtonTouchBarItem *item = [[self alloc] initWithIdentifier:identifier]; item.title = title; item.target = target; item.action = action; return item;
}
+ (instancetype)buttonTouchBarItemWithIdentifier:(NSString *)identifier image:(NSImage *)image target:(id)target action:(SEL)action {
    NSButtonTouchBarItem *item = [[self alloc] initWithIdentifier:identifier]; item.image = image; item.target = target; item.action = action; return item;
}
+ (instancetype)buttonTouchBarItemWithIdentifier:(NSString *)identifier title:(NSString *)title image:(NSImage *)image target:(id)target action:(SEL)action {
    NSButtonTouchBarItem *item = [self buttonTouchBarItemWithIdentifier:identifier title:title target:target action:action]; item.image = image; return item;
}
+ (instancetype)systemCloseButtonItemWithTarget:(id)target action:(SEL)action {
    return [self buttonTouchBarItemWithIdentifier:@"NSTouchBarItemIdentifierClose" title:@"Close" target:target action:action];
}
- (NSButton *)view {
    if (_button == nil) _button = [[NSButton alloc] initWithFrame:NSZeroRect];
    _button.title = self.title ?: @""; _button.image = _image;
    _button.target = _target; _button.action = _action; _button.enabled = self.enabled;
    return _button;
}
- (NSString *)title { return objc_getAssociatedObject(self, @selector(title)); }
- (void)setTitle:(NSString *)v { objc_setAssociatedObject(self, @selector(title), [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (_button) _button.title = v ?: @""; }
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)v { _image = v; if (_button) _button.image = v; }
- (NSColor *)bezelColor { return objc_getAssociatedObject(self, @selector(bezelColor)); }
- (void)setBezelColor:(NSColor *)v { objc_setAssociatedObject(self, @selector(bezelColor), v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)target { return _target; }
- (void)setTarget:(id)v { _target = v; if (_button) _button.target = v; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)v { _action = v; if (_button) _button.action = v; }
- (BOOL)isEnabled { id n = objc_getAssociatedObject(self, @selector(isEnabled)); return n == nil || [n boolValue]; }
- (void)setEnabled:(BOOL)v { objc_setAssociatedObject(self, @selector(isEnabled), @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (_button) _button.enabled = v; }
- (NSString *)customizationLabel { return _customizationLabel ?: self.title; }
- (void)setCustomizationLabel:(NSString *)v { _customizationLabel = [v copy]; }
@end
