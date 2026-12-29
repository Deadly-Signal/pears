// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

typedef unsigned long long NSLevelIndicatorStyle;
enum {
    NSRelevancyLevelIndicatorStyle = 0,
    NSContinuousCapacityLevelIndicatorStyle = 1,
    NSDiscreteCapacityLevelIndicatorStyle = 2,
    NSRatingLevelIndicatorStyle = 3,
    NSRatingLevelIndicatorStyleVibrant = 4
};

@interface NSLevelIndicator : NSControl
@property (nonatomic) double minValue;
@property (nonatomic) double maxValue;
@property (nonatomic) double warningValue;
@property (nonatomic) double criticalValue;
@property (nonatomic) double doubleValue;
@property (nonatomic) NSLevelIndicatorStyle levelIndicatorStyle;
@property (nonatomic, getter=isEditable) signed char editable;
- (void)setDoubleValue:(double)value;
@end
