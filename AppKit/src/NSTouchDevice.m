// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchDevice.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSNumber.h>
#include <math.h>

@implementation NSTouchDevice
- (instancetype)init {
    return [self initWithDeviceID:0 surfaceSize:NSZeroSize];
}

- (instancetype)initWithDeviceID:(unsigned long long)deviceID surfaceSize:(NSSize)size {
    if ((self = [super init])) {
        _deviceID = deviceID;
        _surfaceSize = (isfinite(size.width) && isfinite(size.height) &&
                        size.width >= 0.0 && size.height >= 0.0) ?
            size : NSZeroSize;
        _reserved3[0] = [[NSSet alloc] init];
        _reserved3[1] = [[NSSet alloc] init];
        _reserved3[2] = [NSNumber numberWithBool:YES];
    }
    return self;
}

- (unsigned long long)deviceID { return _deviceID; }
- (NSSize)surfaceSize { return _surfaceSize; }
- (signed char)isAttachedToScreen
{
    return [_reserved3[2] respondsToSelector:@selector(boolValue)] ?
        (signed char)[_reserved3[2] boolValue] : 0;
}
- (NSSet *)touches
{
    return [_reserved3[0] isKindOfClass:[NSSet class]] ? _reserved3[0] : [NSSet set];
}
- (NSSet *)currentTouches
{
    return [_reserved3[1] isKindOfClass:[NSSet class]] ? _reserved3[1] : [NSSet set];
}
- (long long)touchType { return _reserved1; }
// TODO: Populate device state from HID discovery and context-scoped touch delivery.
@end
