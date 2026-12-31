// SPDX-License-Identifier: MIT
#import <AppKit/NSSharingService_Subsystem.h>
#import <objc/runtime.h>

@implementation NSSharingService_Subsystem
+ (instancetype)initForPlugInKit {
    static NSSharingService_Subsystem *subsystem;
    @synchronized (self) {
        if (subsystem == nil) subsystem = [[self alloc] init];
    }
    return subsystem;
}
// TODO: Register and expose the sharing service modular-service endpoints.
@end
