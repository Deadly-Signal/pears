// SPDX-License-Identifier: MIT
#import <AppKit/NSSliderTouchBarItemView.h>

@implementation _NSSliderTouchBarItemView
- (NSSlider *)slider { return _slider; }
- (void)setSlider:(NSSlider *)slider { _slider = slider; [self setNeedsLayout:YES]; }
- (id)target { return _target; }
- (void)setTarget:(id)target { _target = target; }
- (SEL)action { return _action; }
- (void)setAction:(SEL)action { _action = action; }
- (NSString *)label { return _label; }
- (void)setLabel:(NSString *)label { _label = [label copy]; [self setNeedsLayout:YES]; }
- (double)value { return self.slider.doubleValue; }
- (void)setValue:(double)value { self.slider.doubleValue = value; }
- (double)minimumValue { return self.slider.minValue; }
- (void)setMinimumValue:(double)value { self.slider.minValue = value; }
- (double)maximumValue { return self.slider.maxValue; }
- (void)setMaximumValue:(double)value { self.slider.maxValue = value; }
- (double)incrementValue { return self.slider.altIncrementValue; }
- (void)setIncrementValue:(double)value { self.slider.altIncrementValue = value; }
- (double)valueAccessoryWidth { return _valueAccessoryWidth; }
- (void)setValueAccessoryWidth:(double)value { _valueAccessoryWidth = value; [self setNeedsLayout:YES]; }
- (double)minimumSliderWidth { return _minimumSliderWidth; }
- (void)setMinimumSliderWidth:(double)value { _minimumSliderWidth = value; [self setNeedsLayout:YES]; }
- (double)maximumSliderWidth { return _maximumSliderWidth; }
- (void)setMaximumSliderWidth:(double)value { _maximumSliderWidth = value; [self setNeedsLayout:YES]; }
- (signed char)isCollapsed { return _presentationCollapsed; }
- (void)setCollapsed:(signed char)value { _presentationCollapsed = value; [self setNeedsLayout:YES]; }
- (void)updateConstraints { [super updateConstraints]; }
@end
