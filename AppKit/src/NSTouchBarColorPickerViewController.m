// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarColorPickerViewController.h>
#import <AppKit/NSColorList.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSView.h>
#import <objc/runtime.h>

static char NSTouchBarColorPickerViewKey;
@implementation NSTouchBarColorPickerViewController
- (instancetype)initWithNibName:(NSString *)name bundle:(NSBundle *)bundle {
    if ((self = [super initWithNibName:name bundle:bundle])) _allowedColorSpaces = @[];
    return self;
}
- (instancetype)initWithInitialColor:(NSColor *)color {
    if ((self = [self initWithNibName:nil bundle:nil])) _currentColor = [color copy];
    return self;
}
- (id<NSTouchBarColorPickerViewControllerDelegate>)delegate { return _delegate; }
- (void)setDelegate:(id<NSTouchBarColorPickerViewControllerDelegate>)value { _delegate = value; }
- (NSColor *)currentColor { return _currentColor; }
- (void)setCurrentColor:(NSColor *)value { _currentColor = [value copy]; }
- (BOOL)allowsAlpha { return _allowsAlpha; }
- (void)setAllowsAlpha:(BOOL)value { _allowsAlpha = value; }
- (NSArray *)allowedColorSpaces { return _allowedColorSpaces; }
- (void)setAllowedColorSpaces:(NSArray *)value { _allowedColorSpaces = [value copy]; }
- (long long)currentMode { return _currentMode; }
- (void)setCurrentMode:(long long)value { _currentMode = value; }
- (NSColorList *)colorList { return _colorList; }
- (void)setColorList:(NSColorList *)value { _colorList = value; }
- (BOOL)colorListSupportsPressAndHoldVariants { return _supportsPressAndHoldVariants; }
- (void)setColorListSupportsPressAndHoldVariants:(BOOL)value { _supportsPressAndHoldVariants = value; }
- (NSColor *)workingColor { return _currentColor; }
- (NSView *)_currentPreferredPickerView { return self.view; }
- (BOOL)_shouldSwatchBeHidden { return _currentColor == nil; }
- (BOOL)_swatchIsPrearmed { return _currentColor != nil; }
- (void)_pickColor:(NSColor *)color {
    self.currentColor = color;
    if ([_delegate respondsToSelector:@selector(touchBarColorPickerViewController:didPickColor:)])
        [_delegate touchBarColorPickerViewController:self didPickColor:color];
}
- (void)_pickerWillBeginTracking {}
- (void)_pickerDidEndTracking {}
- (void)_pickerDidCancelTracking {}
- (void)switcher:(id)switcher didSelectItemAtIndex:(NSInteger)index { (void)switcher; self.currentMode = index; }
- (void)loadView {
    NSView *view = objc_getAssociatedObject(self, &NSTouchBarColorPickerViewKey);
    if (view == nil) view = [[NSView alloc] initWithFrame:NSZeroRect];
    self.view = view;
}
- (void)setView:(NSView *)view {
    objc_setAssociatedObject(self, &NSTouchBarColorPickerViewKey, view, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [super setView:view];
}
@end
