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
// Backdrop state is owned by Tahoe's private appearance runtime; this class
// exposes only the defaults-backed enablement query.
@end
