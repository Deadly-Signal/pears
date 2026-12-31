// SPDX-License-Identifier: MIT
#import <AppKit/NSSolarium.h>
#import <Foundation/NSUserDefaults.h>

@implementation _NSSolarium
+ (BOOL)isEnabled { return [self isEnabledIgnoringCompatibility]; }
+ (BOOL)isEnabledIgnoringCompatibility
{
    return [[NSUserDefaults standardUserDefaults] boolForKey:@"NSGlassEnabled"];
}
@end
