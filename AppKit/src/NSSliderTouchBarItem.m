// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <AppKit/NSSlider.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PBSliderValue, PBSliderMin, PBSliderMax, PBSliderInc, PBSliderObject, PBSliderLabel, PBSliderTarget, PBSliderAction;
@implementation NSSliderTouchBarItem
- (NSSlider *)slider {
    NSSlider *s = objc_getAssociatedObject(self, &PBSliderObject);
    if (s == nil) { s = [[NSSlider alloc] initWithFrame:NSZeroRect]; s.minValue = self.minimumValue; s.maxValue = self.maximumValue; s.value = self.value; objc_setAssociatedObject(self, &PBSliderObject, s, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    return s;
}
- (void)setSlider:(NSSlider *)v { objc_setAssociatedObject(self, &PBSliderObject, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSView *)view { return self.slider; }
- (double)value { return [objc_getAssociatedObject(self, &PBSliderValue) doubleValue]; }
- (void)setValue:(double)v { if (v < self.minimumValue) v = self.minimumValue; if (v > self.maximumValue) v = self.maximumValue; objc_setAssociatedObject(self, &PBSliderValue, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); NSSlider *s = objc_getAssociatedObject(self, &PBSliderObject); if (s) s.value = v; }
- (double)doubleValue { return self.value; }
- (void)setDoubleValue:(double)v { self.value = v; }
- (double)minimumValue { id v = objc_getAssociatedObject(self, &PBSliderMin); return v == nil ? 0 : [v doubleValue]; }
- (void)setMinimumValue:(double)v { objc_setAssociatedObject(self, &PBSliderMin, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (self.value < v) self.value = v; NSSlider *s = objc_getAssociatedObject(self, &PBSliderObject); if (s) s.minValue = v; }
- (double)maximumValue { id v = objc_getAssociatedObject(self, &PBSliderMax); return v == nil ? 1 : [v doubleValue]; }
- (void)setMaximumValue:(double)v { objc_setAssociatedObject(self, &PBSliderMax, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); if (self.value > v) self.value = v; NSSlider *s = objc_getAssociatedObject(self, &PBSliderObject); if (s) s.maxValue = v; }
- (double)incrementValue { return [objc_getAssociatedObject(self, &PBSliderInc) doubleValue]; }
- (void)setIncrementValue:(double)v { objc_setAssociatedObject(self, &PBSliderInc, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); NSSlider *s = objc_getAssociatedObject(self, &PBSliderObject); if (s) s.incrementValue = v; }
- (NSString *)label { return objc_getAssociatedObject(self, &PBSliderLabel); }
- (void)setLabel:(NSString *)v { objc_setAssociatedObject(self, &PBSliderLabel, [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)target { return objc_getAssociatedObject(self, &PBSliderTarget); }
- (void)setTarget:(id)v { objc_setAssociatedObject(self, &PBSliderTarget, v, OBJC_ASSOCIATION_ASSIGN); }
- (SEL)action { return NSSelectorFromString(objc_getAssociatedObject(self, &PBSliderAction)); }
- (void)setAction:(SEL)v { objc_setAssociatedObject(self, &PBSliderAction, v ? NSStringFromSelector(v) : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSString *)customizationLabel { return objc_getAssociatedObject(self, @selector(customizationLabel)) ?: self.identifier; }
- (void)setCustomizationLabel:(NSString *)v { objc_setAssociatedObject(self, @selector(customizationLabel), [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@end
