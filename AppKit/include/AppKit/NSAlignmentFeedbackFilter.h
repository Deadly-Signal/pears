// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSObject.h>

@protocol NSAlignmentFeedbackToken <NSObject>
@end

@interface NSAlignmentFeedbackFilter : NSObject
+ (unsigned long long)inputEventMask;
- (id)_actuationBlock;
- (id)_alignmentFeedbackFilterImpl;
- (void)_setActuationBlock:(id)block coalesce:(signed char)coalesce;
- (void)_setSnapDistance:(double)distance;
- (void)_updateDragOnLocation:(NSPoint)location timestamp:(double)timestamp
                modifierFlags:(unsigned long long)flags recognizer:(id)recognizer;
- (id<NSAlignmentFeedbackToken>)alignmentFeedbackTokenForHorizontalMovementInView:(NSView *)view
                                                                          previousX:(double)previousX
                                                                            alignedX:(double)alignedX
                                                                             defaultX:(double)defaultX;
- (id<NSAlignmentFeedbackToken>)alignmentFeedbackTokenForMovementInView:(NSView *)view
                                                          previousPoint:(NSPoint)previousPoint
                                                            alignedPoint:(NSPoint)alignedPoint
                                                             defaultPoint:(NSPoint)defaultPoint;
- (id<NSAlignmentFeedbackToken>)alignmentFeedbackTokenForVerticalMovementInView:(NSView *)view
                                                                        previousY:(double)previousY
                                                                          alignedY:(double)alignedY
                                                                           defaultY:(double)defaultY;
- (void)performFeedback:(id<NSAlignmentFeedbackToken>)feedback
        performanceTime:(unsigned long long)performanceTime;
- (void)updateWithEvent:(id)event;
- (void)updateWithPanRecognizer:(id)recognizer;
@end
