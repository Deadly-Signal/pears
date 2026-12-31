// SPDX-License-Identifier: MIT
#import <AppKit/NSSolarium.h>
#import <Foundation/NSUserDefaults.h>

@implementation _NSSolarium
- (instancetype)init
{
    return [super init];
}
+ (BOOL)isEnabled { return [self isEnabledIgnoringCompatibility]; }
+ (BOOL)isEnabledIgnoringCompatibility
{
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"NSGlassEnabled"];
}
// TODO: Add backdrop/appearance state only when its Tahoe private runtime
// dependency is available; the inspected class has no callable behavior here.
@end
