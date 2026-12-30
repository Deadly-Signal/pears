// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

@class NSImage;
@class NSColor;

typedef unsigned long long NSLevelIndicatorStyle;
typedef unsigned long long NSTickMarkPosition;
typedef unsigned long long NSLevelIndicatorPlaceholderVisibility;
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

enum {
    NSLevelIndicatorPlaceholderVisibilityAutomatic = 0,
    NSLevelIndicatorPlaceholderVisibilityAlways = 1,
    NSLevelIndicatorPlaceholderVisibilityWhileEditing = 2,
    NSLevelIndicatorPlaceholderVisibilityNever = 3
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
@property (nonatomic) signed char drawsTieredCapacityLevels;
@property (nonatomic, copy) NSColor *fillColor;
@property (nonatomic, copy) NSColor *warningFillColor;
@property (nonatomic, copy) NSColor *criticalFillColor;
@property (nonatomic) NSLevelIndicatorPlaceholderVisibility placeholderVisibility;
@property (nonatomic, retain) NSImage *ratingImage;
@property (nonatomic, retain) NSImage *ratingPlaceholderImage;
- (double)tickMarkValueAtIndex:(long long)index;
- (NSRect)rectOfTickMarkAtIndex:(long long)index;
- (void)updateCell:(id)cell;
- (void)setDoubleValue:(double)value;
- (void)drawRect:(NSRect)dirtyRect;
- (void)mouseDown:(id)event;
@end
