// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSClipView.h>
#import <AppKit/NSTouchBarItemView.h>
#import <AppKit/NSSlider.h>
#import <AppKit/NSSliderAccessory.h>
#import <AppKit/NSStackView.h>

@class NSLayoutConstraint;

@interface _NSSliderTouchBarItemView : NSView {
@private
    id _autounbinder;
    NSSlider *_slider;
    id _target;
    SEL _action;
    NSStackView *_layoutView;
    NSString *_label;
    NSSliderAccessory *_minimumValueAccessory;
    NSSliderAccessory *_maximumValueAccessory;
    double _valueAccessoryWidth;
    double _minimumSliderWidth;
    double _maximumSliderWidth;
    signed char _modelCollapsed;
    signed char _presentationCollapsed;
    signed char _showsValueAccessories;
    signed char _showsLabel;
    NSLayoutConstraint *_minimumSliderWidthConstraint;
    NSLayoutConstraint *_maximumSliderWidthConstraint;
}
@property (nonatomic, strong) NSSlider *slider;
@property (nonatomic, weak) id target;
@property (nonatomic) SEL action;
@property (nonatomic, copy) NSString *label;
@property (nonatomic) double value;
@property (nonatomic) double minimumValue;
@property (nonatomic) double maximumValue;
@property (nonatomic) double incrementValue;
@property (nonatomic) double valueAccessoryWidth;
@property (nonatomic) double minimumSliderWidth;
@property (nonatomic) double maximumSliderWidth;
@property (nonatomic, getter=isCollapsed) signed char collapsed;
- (void)updateConstraints;
@end
