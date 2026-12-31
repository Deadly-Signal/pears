// SPDX-License-Identifier: MIT
#import <AppKit/NSObservableDefaults.h>

static NSOsPDefaults *PearsOsPDefaults;
@implementation NSOsPDefaults
// TODO: Verify the private OSP suite identifier and system synchronization behavior.
+ (instancetype)sharedInstance
{
    @synchronized(self) {
        if (PearsOsPDefaults == nil)
            PearsOsPDefaults = [[self alloc] initWithSuiteName:@"com.apple.os"];
        return PearsOsPDefaults;
    }
}
@end
