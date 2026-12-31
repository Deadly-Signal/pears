// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSControl.h>

@class NSTrackingArea, NSCell;

@interface NSStepper : NSControl {
@private
    NSTrackingArea *_stepperTrackingArea;
    struct {
        NSRect trackingRect;
        double lastActionTimestamp;
        signed char isTrackingUp;
        signed char isHovered;
        signed char isTrackingWithPressure;
    } _trackingState;
    unsigned int _cellIsStepperCell : 1;
    unsigned int _hasDrawRectOverride : 1;
}

- (instancetype)initWithFrame:(NSRect)frame;
@property (nonatomic) double minValue;
@property (nonatomic) double maxValue;
@property (nonatomic) double increment;
@property (nonatomic) double doubleValue;
@property (nonatomic) signed char valueWraps;
@property (nonatomic) signed char autorepeat;
@property (nonatomic, getter=isHighlighted) signed char highlighted;
- (void)setObjectValue:(id)value;
- (double)doubleValue;
- (void)setDoubleValue:(double)value;
- (void)setCell:(NSCell *)cell;
- (void)drawRect:(NSRect)dirtyRect;
- (void)moveUp:(id)sender;
- (void)moveDown:(id)sender;
- (BOOL)acceptsFirstResponder;
- (void)keyDown:(id)event;
- (void)_doSingleStep:(signed char)step;
- (long long)hitTestForPoint:(NSPoint)point inTrackingRect:(NSRect)rect
             inReferenceView:(NSView *)view;
- (NSString *)accessibilityLabel;
- (id)accessibilityValue;
- (signed char)accessibilityPerformIncrement;
- (signed char)accessibilityPerformDecrement;
@end
