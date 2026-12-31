// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <AppKit/NSEvent.h>

@interface NSEventTracker : NSObject {
@protected
    signed char _wantsEventCoalescing;
    signed char _wantsPeriodicCallbacks;
    signed char _wantsKeyboardEvents;
    unsigned long long _deviceID;
    unsigned long long _modifierFlags;
    unsigned long long _phase;
    NSEvent *_currentEvent;
}
@property (retain) NSEvent *currentEvent;
@property unsigned long long deviceID;
@property unsigned long long phase;
@property unsigned long long modifierFlags;
@property signed char wantsEventCoalescing;
@property signed char wantsPeriodicCallbacks;
@property signed char wantsKeyboardEvents;
- (void)trackEvent:(NSEvent *)event usingHandler:(void (^)(NSEvent *event))handler;
@end

@interface NSDragEventTracker : NSEventTracker {
@protected
    unsigned long long _discardEventMask;
    double _movementThreshold;
    double _timeoutThreshold;
    signed char _routesScrollWheelEventsToWindow;
    signed char _wantsRightMouseEvents;
    double _gestureAmount;
    long long _stage;
    NSPoint _location;
}
@property NSPoint location;
@property double gestureAmount;
@property long long stage;
@property signed char wantsRightMouseEvents;
@property signed char routesScrollWheelEventsToWindow;
@property unsigned long long discardEventMask;
@property double movementThreshold;
@property double timeoutThreshold;
- (NSPoint)locationInView:(id)view;
@end
