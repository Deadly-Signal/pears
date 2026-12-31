// SPDX-License-Identifier: MIT
#import <AppKit/NSObservableDefaults.h>

static NSOSPDefaults *PearsOSPDefaults;
@implementation NSOSPDefaults
// TODO: Verify the private OSP suite identifier and system synchronization behavior.
+ (instancetype)sharedInstance
{
    @synchronized(self) {
        if (PearsOSPDefaults == nil)
            PearsOSPDefaults = [[self alloc] initWithSuiteName:@"com.apple.os"];
        return PearsOSPDefaults;
    }
}
@end
