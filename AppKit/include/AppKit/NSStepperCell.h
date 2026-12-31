// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSActionCell.h>

@protocol _NSStepperTrackable <NSObject>
@end

@interface NSStepperCell : NSActionCell <_NSStepperTrackable> {
@private
    id _visualProvider;
    double _value;
    double _minValue;
    double _maxValue;
    double _increment;
    struct {
        unsigned int valueWraps : 1;
        unsigned int autorepeat : 1;
        unsigned int drawing : 1;
        unsigned int isTrackingWithPressure : 1;
        unsigned int subclassOverridesDrawing : 1;
        unsigned int wantsBackground : 1;
        unsigned int controlViewIsStepper : 1;
    } _stFlags;
    struct {
        NSRect trackingRect;
        double lastActionTimestamp;
        signed char isTrackingUp;
        signed char isHovered;
        signed char isTrackingWithPressure;
    } _trackingState;
}
- (instancetype)init;
- (double)minValue;
- (void)setMinValue:(double)value;
- (double)maxValue;
- (void)setMaxValue:(double)value;
- (double)increment;
- (void)setIncrement:(double)value;
- (signed char)valueWraps;
- (void)setValueWraps:(signed char)value;
- (signed char)autorepeat;
- (void)setAutorepeat:(signed char)value;
- (double)doubleValue;
- (void)setDoubleValue:(double)value;
- (void)_doSingleStep:(signed char)step inView:(id)view;
- (NSSize)cellSizeForBounds:(NSRect)bounds;
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view;
@end
