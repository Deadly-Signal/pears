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
// TODO: Implement the appearance/backdrop behavior once its private runtime
// dependencies are available; Tahoe's inspected class exposes no such methods.
@end
