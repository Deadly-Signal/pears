// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSActionCell.h>
#import <AppKit/NSLevelIndicator.h>

@interface NSLevelIndicatorCell : NSActionCell {
@private
    double _value;
    double _minValue;
    double _maxValue;
    double _warningValue;
    double _criticalValue;
    int _numberOfTickMarks;
    int _numberOfMajorTickMarks;
    struct {
        unsigned int indicatorStyle : 4;
        unsigned int tickMarkPosition : 1;
        unsigned int selectable : 1;
        unsigned int placeholderVisibility : 2;
        unsigned int tieredCapacity : 1;
        unsigned int reserved : 23;
    } _liFlags;
    id _aux;
    id _visualProvider;
}

- (instancetype)init;
- (instancetype)initWithLevelIndicatorStyle:(NSLevelIndicatorStyle)style;
@property (nonatomic) double minValue;
@property (nonatomic) double maxValue;
@property (nonatomic) double warningValue;
@property (nonatomic) double criticalValue;
@property (nonatomic) double doubleValue;
@property (nonatomic) NSLevelIndicatorStyle levelIndicatorStyle;
@property (nonatomic) NSTickMarkPosition tickMarkPosition;
@property (nonatomic) long long numberOfTickMarks;
@property (nonatomic) long long numberOfMajorTickMarks;
@property (nonatomic, getter=isEditable) signed char editable;
- (NSSize)indicatorSize;
- (NSRect)rectOfTickMarkAtIndex:(long long)index;
- (double)tickMarkValueAtIndex:(long long)index;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view;
- (BOOL)startTrackingAt:(NSPoint)point inView:(id)view;
- (BOOL)continueTracking:(NSPoint)lastPoint at:(NSPoint)point inView:(id)view;
- (void)stopTracking:(NSPoint)lastPoint at:(NSPoint)point
              inView:(id)view mouseIsUp:(BOOL)mouseIsUp;
- (BOOL)trackMouse:(id)event inRect:(NSRect)rect ofView:(id)view
      untilMouseUp:(BOOL)untilMouseUp;
- (id)accessibilityRoleAttribute;
- (id)accessibilityValueAttribute;
- (id)accessibilityMinValueAttribute;
- (id)accessibilityMaxValueAttribute;
- (id)accessibilityWarningValueAttribute;
- (id)accessibilityCriticalValueAttribute;
@end
