// SPDX-License-Identifier: MIT
#import <AppKit/NSObservableDefaults.h>

static NSOSPDefaults *PearsOSPDefaults;
@implementation NSOSPDefaults
// Suite identifier follows the class's observed OSP naming convention; live
// preference-domain behavior remains dependent on the system defaults service.
+ (instancetype)sharedInstance
{
    @synchronized(self) {
        if (PearsOSPDefaults == nil)
            PearsOSPDefaults = [[self alloc] initWithSuiteName:@"com.apple.os"];
        return PearsOSPDefaults;
    }
}
@end
