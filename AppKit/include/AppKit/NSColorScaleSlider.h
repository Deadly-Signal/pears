// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSSlider.h>
#import <AppKit/NSActionCell.h>
#import <AppKit/NSEdgeInsets.h>
#import <AppKit/NSColor.h>

@class CADisplayLink, CAMediaTimingFunction, NSSliderAccessory;

@interface NSSliderCell : NSActionCell {
@private
    NSRect _trackRect;
    double _neutralValue;
    double _previousValue;
    double _originalValue;
    double _knobOffset;
    double _altIncValue;
    double _displayValue;
    signed char _valueAnimationEnabled;
    signed char _isCompatibleWithValueAnimation;
    signed char _isAnimatingValue;
    double _animateToValue;
    double _animateFromValue;
    CADisplayLink *_valueAnimationDisplayLink;
    CAMediaTimingFunction *_valueAnimationTimingFunction;
    double _valueAnimationStartTime;
    id _tickMarkProminence;
    double _defaultValue;
    long long _trackingPressureStage;
    NSSliderAccessory *_minimumValueAccessory;
    NSSliderAccessory *_maximumValueAccessory;
    id _visualProvider;
    id _repeatTimer;
    NSColor *_trackFillColor;
    NSView *_cachedControlViewForVibrancy;
    signed char _cachedDisallowsVibrancy;
    long long __tintProminence;
    signed char _hidesKnob;
    int _numberOfTickMarks;
    double _value;
    double _maxValue;
    double _minValue;
    struct {
        unsigned int weAreVertical : 1;
        unsigned int weAreVerticalSet : 1;
        unsigned int weHaveStickyOrientation : 1;
        unsigned int isPressed : 1;
        unsigned int allowsTickMarkValuesOnly : 1;
        unsigned int tickMarkPosition : 1;
        unsigned int sliderType : 2;
        unsigned int drawing : 1;
        unsigned int snappedToTickMark : 1;
        unsigned int snappedToPreviousValue : 1;
        unsigned int snappedToDefaultValue : 1;
        unsigned int snappingAllowed : 1;
        unsigned int collapseOnResize : 1;
        unsigned int startedOnAccessory : 1;
        unsigned int explicitlySetVisualProvider : 1;
        unsigned int explicitlySetNeutralValue : 1;
        unsigned int reserved : 15;
    } _scFlags;
}
- (void)drawBarInside:(NSRect)rect flipped:(BOOL)flipped;
- (NSRect)knobRectFlipped:(BOOL)flipped;
- (NSRect)rectOfTickMarkAtIndex:(NSInteger)index;
- (void)drawTickMarks;
- (BOOL)isOpaque;
@end

@interface NSColorScaleSlider : NSSlider
+ (void)setCellClass:(Class)cellClass;
@property (nonatomic) BOOL flippedHorizontally;
- (void)setColor:(NSColor *)color;
- (void)setDrawsTrackAsColorScaleType:(NSInteger)type;
@end

@interface NSColorScaleSliderCell : NSSliderCell {
@private
    NSInteger _scaleType;
    id _scaleBitmap;
    signed char _scaleBitmapValid;
    NSColor *_scaleColor;
    signed char _flippedHorizontally;
}
@property (nonatomic) BOOL flippedHorizontally;
- (void)setColor:(NSColor *)color;
- (void)setDrawsTrackAsColorScaleType:(NSInteger)type;
@end
