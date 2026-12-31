// SPDX-License-Identifier: MIT
#import <AppKit/NSColorPicker.h>
#import <AppKit/NSColorPanel.h>
#import <AppKit/NSColorScaleSlider.h>
#import <AppKit/NSSlider.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>

static char NSColorPickerSlidersModeKey;
static char NSColorPickerSlidersColorKey;

@interface NSColorPickerSliders (Private)
- (void)sliderChanged:(NSSlider *)slider;
@end

@implementation NSColorPickerSliders
- (instancetype)initWithPickerMask:(unsigned long long)mask colorPanel:(NSColorPanel *)panel
{
    self = [super initWithPickerMask:mask colorPanel:panel];
    if (self != nil) modeMask = (long long)mask;
    return self;
}
- (BOOL)supportsMode:(NSInteger)mode
{
    return mode == 0 || mode == 1 || mode == 3;
}
- (NSInteger)currentMode
{
    NSNumber *mode = objc_getAssociatedObject(self, &NSColorPickerSlidersModeKey);
    return mode == nil ? 1 : mode.integerValue;
}
- (void)setMode:(NSInteger)mode
{
    if (![self supportsMode:mode]) return;
    objc_setAssociatedObject(self, &NSColorPickerSlidersModeKey, @(mode),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_slidersView == nil) {
        _slidersView = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 250, 142)];
        _slidersView.autoresizesSubviews = YES;
        for (NSInteger index = 0; index < 3; index++) {
            NSColorScaleSlider *slider = [[NSColorScaleSlider alloc]
                initWithFrame:NSMakeRect(8, 100 - index * 36, 234, 24)];
            slider.minimumValue = 0.0;
            slider.maximumValue = 1.0;
            slider.target = self;
            slider.action = @selector(sliderChanged:);
            slider.tag = index;
            [_slidersView addSubview:slider];
        }
    }
    [self setColor:self.colorPanel.color];
}
- (NSView *)provideNewView:(BOOL)initialViewRequest
{
    (void)initialViewRequest;
    [self setMode:self.currentMode];
    return _slidersView;
}
- (NSView *)slidersView { return _slidersView; }
- (void)setSlidersView:(NSView *)view { _slidersView = view; }
- (void)setColor:(NSColor *)color
{
    if (color == nil) return;
    objc_setAssociatedObject(self, &NSColorPickerSlidersColorKey, color,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (NSView *view in _slidersView.subviews) {
        if (![view isKindOfClass:[NSSlider class]]) continue;
        NSSlider *slider = (NSSlider *)view;
        double value = slider.tag == 0 ? color.redComponent :
                       slider.tag == 1 ? color.greenComponent : color.blueComponent;
        if (self.currentMode == 0) value = color.whiteComponent;
        else if (self.currentMode == 3)
            value = slider.tag == 0 ? color.hueComponent :
                    slider.tag == 1 ? color.saturationComponent :
                                      color.brightnessComponent;
        slider.doubleValue = fmin(1.0, fmax(0.0, value));
    }
}
- (NSColor *)color
{
    return objc_getAssociatedObject(self, &NSColorPickerSlidersColorKey) ?:
        self.colorPanel.color;
}
- (void)sliderChanged:(NSSlider *)slider
{
    double first = 0.0, second = 0.0, third = 0.0;
    for (NSView *view in _slidersView.subviews) {
        if (![view isKindOfClass:[NSSlider class]]) continue;
        NSSlider *component = (NSSlider *)view;
        if (component.tag == 0) first = component.doubleValue;
        else if (component.tag == 1) second = component.doubleValue;
        else third = component.doubleValue;
    }
    NSColor *color = self.currentMode == 0
        ? [NSColor colorWithCalibratedWhite:first alpha:self.colorPanel.alpha]
        : self.currentMode == 3
        ? [NSColor colorWithCalibratedHue:first saturation:second brightness:third
                                     alpha:self.colorPanel.alpha]
        : [NSColor colorWithCalibratedRed:first green:second blue:third
                                     alpha:self.colorPanel.alpha];
    (void)slider;
    self.colorPanel.color = color;
}
- (void)forceSetMode:(NSInteger)mode { [self setMode:mode]; }
@end
