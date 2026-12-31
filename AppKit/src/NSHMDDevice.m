// SPDX-License-Identifier: MIT
#import <AppKit/NSHMDDisplayLink.h>

@implementation NSHMDDevice
// TODO: Enumerate devices when the SLSHMD discovery entry point is exposed by
// the window-server SDK; no discovery symbol is declared in the current SDK.
+ (NSArray *)devices { return @[]; }
- (instancetype)initWithSLSHMD:(struct _SLSHMD *)hmd {
    self = [super init];
    if (self) { _hmd = hmd; _attached = hmd != NULL; _acquired = hmd != NULL; _awake = 0; }
    return self;
}
- (signed char)isAttached { return _attached != 0; }
- (signed char)isAvailable { return _attached != 0 && _acquired != 0; }
- (signed char)isAwake { return _awake != 0; }
- (NSString *)name { return nil; }
- (unsigned long long)vendorID { return 0; }
- (unsigned long long)productID { return 0; }
- (unsigned long long)serialNumber { return 0; }
- (void)dealloc { _hmd = NULL; _attached = 0; _acquired = 0; _awake = 0; }
@end
