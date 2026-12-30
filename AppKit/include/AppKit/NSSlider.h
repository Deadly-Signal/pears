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
@property (nonatomic) double minValue;
@property (nonatomic) double maxValue;
@property (nonatomic, getter=isVertical) BOOL vertical;
@property (nonatomic) unsigned long long sliderType;

- (BOOL)accessibilityPerformIncrement;
- (BOOL)accessibilityPerformDecrement;

@end
