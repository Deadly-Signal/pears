// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>

@class NSSet<ObjectType>;
@class NSTouch;

@interface NSTouchDevice : NSObject {
@private
    unsigned long long _deviceID;
    long long _reserved1;
    double _reserved2;
    long long _flags;
    NSSize _surfaceSize;
    id _reserved3[3];
    id _lastEndedTouches;
}
@property (readonly) unsigned long long deviceID;
@property (readonly) NSSize surfaceSize;
@property (readonly, getter=isAttachedToScreen) signed char attachedToScreen;
@property (readonly, copy) NSSet<NSTouch *> *touches;
@property (readonly, copy) NSSet<NSTouch *> *currentTouches;
@property (readonly) long long touchType;
- (instancetype)initWithDeviceID:(unsigned long long)deviceID surfaceSize:(NSSize)size;
@end
