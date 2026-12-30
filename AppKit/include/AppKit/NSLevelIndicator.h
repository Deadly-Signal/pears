// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

typedef unsigned long long NSLevelIndicatorStyle;
typedef unsigned long long NSTickMarkPosition;
enum {
    NSRelevancyLevelIndicatorStyle = 0,
    NSContinuousCapacityLevelIndicatorStyle = 1,
    NSDiscreteCapacityLevelIndicatorStyle = 2,
    NSRatingLevelIndicatorStyle = 3,
    NSRatingLevelIndicatorStyleVibrant = 4
};

enum {
    NSTickMarkPositionBelow = 0,
    NSTickMarkPositionAbove = 1
};

@interface NSLevelIndicator : NSControl
@property (nonatomic) double minValue;
@property (nonatomic) double maxValue;
@property (nonatomic) double warningValue;
@property (nonatomic) double criticalValue;
@property (nonatomic) double doubleValue;
@property (nonatomic) NSLevelIndicatorStyle levelIndicatorStyle;
@property (nonatomic, getter=isEditable) signed char editable;
@property (nonatomic) NSTickMarkPosition tickMarkPosition;
@property (nonatomic) long long numberOfTickMarks;
@property (nonatomic) long long numberOfMajorTickMarks;
- (double)tickMarkValueAtIndex:(long long)index;
- (void)setDoubleValue:(double)value;
@end
