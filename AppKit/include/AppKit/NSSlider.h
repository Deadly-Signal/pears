// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

@class NSDictionary;

@interface NSSlider : NSControl {
@private
    __weak id _delegate;
    NSDictionary *_tickMarkLayoutPoints;
}

@property (nonatomic, weak) id delegate;
@property (nonatomic) double value;
@property (nonatomic) double minimumValue;
@property (nonatomic) double maximumValue;
@property (nonatomic) double incrementValue;
@property (nonatomic) double altIncrementValue;
@property (nonatomic, readonly) double knobThickness;
@property (nonatomic) double minValue;
@property (nonatomic) double maxValue;
@property (nonatomic, getter=isVertical) BOOL vertical;
@property (nonatomic) unsigned long long sliderType;
@property (nonatomic) unsigned long long controlSize;
@property (nonatomic) long long numberOfTickMarks;
@property (nonatomic) unsigned long long tickMarkPosition;
@property (nonatomic) BOOL allowsTickMarkValuesOnly;

- (BOOL)accessibilityPerformIncrement;
- (BOOL)accessibilityPerformDecrement;
- (double)tickMarkValueAtIndex:(long long)index;
- (double)normalizedTickMarkValueAtIndex:(long long)index;
- (double)closestTickMarkValueToValue:(double)value;
- (NSRect)rectOfTickMarkAtIndex:(long long)index;
- (long long)indexOfTickMarkAtPoint:(NSPoint)point;
- (BOOL)acceptsFirstResponder;
- (void)keyDown:(id)event;
- (void)mouseDown:(id)event;

@end
