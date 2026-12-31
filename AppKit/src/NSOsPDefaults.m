// SPDX-License-Identifier: MIT
#import <AppKit/NSObservableDefaults.h>

static NSOSPDefaults *PearsOSPDefaults;
@implementation NSOSPDefaults
// TODO: Confirm the Tahoe OSP suite identifier against runtime behavior.
+ (instancetype)sharedInstance
{
    @synchronized(self) {
        if (PearsOSPDefaults == nil)
            PearsOSPDefaults = [[self alloc] initWithSuiteName:@"com.apple.os"];
        return PearsOSPDefaults;
    }
}
@end
