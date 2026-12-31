// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <AppKit/NSEvent.h>
@class NSView;

@interface NSMouseTracker : NSObject {
@protected
    NSPoint _initialPoint, _previousPoint, _currentPoint;
    NSEvent *_initialEvent, *_previousEvent, *_currentEvent;
    NSView *_view;
    id _delegate;
    double _delay, _interval;
    int _eventMask;
    unsigned long long _trackingConstraint;
    unsigned int _trackingConstraintKeyMask;
    struct { unsigned int startTracking:1, continueTracking:1, stopTracking:1, constrainPoint:1, handlePeriodicEvents:1, reserved:27; } _delegateRespondTo;
}
- (instancetype)init;
- (id)delegate;
- (NSView *)view;
- (double)delay;
- (double)interval;
- (NSPoint)initialPoint;
- (NSPoint)previousPoint;
- (NSPoint)currentPoint;
- (NSEvent *)initialEvent;
- (NSEvent *)previousEvent;
- (long long)eventMask;
- (void)setEventMask:(long long)mask;
- (void)setPeriodicDelay:(double)delay interval:(double)interval;
- (unsigned long long)trackingConstraint;
- (void)setTrackingConstraint:(unsigned long long)constraint;
- (unsigned long long)trackingConstraintKeyMask;
- (void)setTrackingConstraintKeyMask:(unsigned long long)mask;
- (NSPoint)_getLocalPoint:(NSPoint)point;
- (NSPoint)_constrainPoint:(NSPoint)point withEvent:(NSEvent *)event;
- (NSEvent *)nextEventForWindow:(id)window;
- (signed char)startTrackingWithEvent:(NSEvent *)event inView:(NSView *)view withDelegate:(id)delegate;
- (signed char)continueTrackingWithEvent:(NSEvent *)event;
- (signed char)stopTrackingWithEvent:(NSEvent *)event;
- (signed char)trackWithEvent:(NSEvent *)event inView:(NSView *)view withDelegate:(id)delegate;
- (void)_setDelegate:(id)delegate;
- (void)_releaseEvents;
@end
