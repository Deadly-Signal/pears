// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSView;
@class NSTouchDevice;

typedef unsigned long long NSTouchPhase;
enum {
    NSTouchPhaseBegan = 1,
    NSTouchPhaseMoved = 2,
    NSTouchPhaseStationary = 3,
    NSTouchPhaseEnded = 4,
    NSTouchPhaseCancelled = 5
};

typedef NS_ENUM(long long, NSTouchType) {
    NSTouchTypeDirect = 0,
    NSTouchTypeIndirect = 1
};

@interface NSTouch : NSObject <NSCopying> {
@private
    long long _index;
    id _identity;
    unsigned long long _phase;
    NSPoint _pos1;
    struct { unsigned int _resting:1; unsigned int _locIsPixels:1; } _flags;
    NSView *_view;
    double _force;
    NSPoint _pos0;
    long long _touchType;
    id _device;
    NSSize _deviceSize;
    long long _contextId;
    double _timestamp;
}
@property (readonly) id identity;
@property (readonly) NSTouchPhase phase;
@property (readonly) NSPoint normalizedPosition;
@property (readonly) NSPoint previousNormalizedPosition;
@property (readonly) NSSize deviceSize;
@property (readonly) double timestamp;
@property (readonly, getter=isResting) signed char resting;
@property (readonly, retain) NSTouchDevice *device;
@property (readonly) NSTouchType type;
@property (readonly) double magnitude;
@property (readonly, getter=isPrimary) signed char primary;
- (NSPoint)locationInView:(NSView *)view;
- (NSPoint)previousLocationInView:(NSView *)view;
- (instancetype)initWithIdentity:(id)identity phase:(NSTouchPhase)phase
               normalizedPosition:(NSPoint)position type:(NSTouchType)type
                         device:(NSTouchDevice *)device;
@end
