// SPDX-License-Identifier: MIT
#import <AppKit/NSTouch.h>
#import <AppKit/NSTouchDevice.h>

int main(void)
{
    NSTouchDevice *device = [[NSTouchDevice alloc] initWithDeviceID:42
        surfaceSize:NSMakeSize(1000.0, 800.0)];
    NSTouch *touch = [[NSTouch alloc] initWithIdentity:@"finger-1"
        phase:NSTouchPhaseBegan normalizedPosition:NSMakePoint(0.25, 0.75)
        type:NSTouchTypeDirect device:device];
    if (device.deviceID != 42 || !NSEqualSizes(device.surfaceSize, NSMakeSize(1000.0, 800.0)))
        return 1;
    if (![touch.identity isEqual:@"finger-1"] || touch.phase != NSTouchPhaseBegan ||
        !NSEqualPoints(touch.normalizedPosition, NSMakePoint(0.25, 0.75)) ||
        touch.type != NSTouchTypeDirect || touch.device != device || !touch.isPrimary)
        return 2;
    return 0;
}
