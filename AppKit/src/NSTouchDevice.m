// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchDevice.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSNumber.h>

@implementation NSTouchDevice
- (instancetype)init {
    return [self initWithDeviceID:0 surfaceSize:NSZeroSize];
}

- (instancetype)initWithDeviceID:(unsigned long long)deviceID surfaceSize:(NSSize)size {
    if ((self = [super init])) {
        _deviceID = deviceID;
        _surfaceSize = size;
        _reserved3[0] = [[NSSet alloc] init];
        _reserved3[1] = [[NSSet alloc] init];
        _reserved3[2] = [NSNumber numberWithBool:YES];
    }
    return self;
}

- (unsigned long long)deviceID { return _deviceID; }
- (NSSize)surfaceSize { return _surfaceSize; }
- (signed char)isAttachedToScreen { return (signed char)[_reserved3[2] boolValue]; }
- (NSSet *)touches { return _reserved3[0]; }
- (NSSet *)currentTouches { return _reserved3[1]; }
- (long long)touchType { return _reserved1; }
// TODO: Populate touch sets, attachment state, and touch type from HID/event delivery.
@end
