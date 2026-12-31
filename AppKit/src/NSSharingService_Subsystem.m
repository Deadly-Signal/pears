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
// TODO: Register modular-service endpoints once the PlugInKit service
// registration API is present in this SDK; this class currently provides the
// singleton initialization surface only.
@end
