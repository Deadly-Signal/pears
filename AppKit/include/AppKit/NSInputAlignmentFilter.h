// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSObject.h>

@class NSTimer;

@interface NSInputAlignmentFilter : NSObject {
@private
    long long _reserved0;
    long long _flags;
    id _velocityFilter;
    NSTimer *_periodicUpdateTimer;
    NSPoint _currentLocation;
    double _currentTimestamp;
    double _lastMovementTimestamp;
    unsigned long long _modifierFlags;
    NSPoint _movementSinceLastAlignment;
    NSPoint _cumulativeMovementSinceLastAlignment;
    NSPoint _lastAlignmentDistance;
    id _references[4];
    id _reserved1;
}
+ (unsigned long long)filterInputEventMask;
+ (unsigned long long)inputEventMask;
- (BOOL)alignDistance:(NSPoint)distance;
- (BOOL)alignHorizontalDistance:(double)distance;
- (BOOL)alignVerticalDistance:(double)distance;
- (void)filterActionInputUsingPanRecognizer:(id)recognizer;
- (void)filterInputEvent:(id)event;
- (void)updateWithEvent:(id)event;
- (void)updateWithPanRecognizer:(id)recognizer;
- (BOOL)processAlignment:(NSPoint)alignment ofReference:(id)reference againstGuide:(id)guide;
- (BOOL)processHorizontalAlignment:(double)alignment ofReference:(id)reference againstVerticalGuide:(id)guide;
- (BOOL)processVerticalAlignment:(double)alignment ofReference:(id)reference againstHorizontalGuide:(id)guide;
@end
