// SPDX-License-Identifier: MIT
#import <AppKit/NSEnvironmentSceneSpecification.h>
#import <Foundation/NSArray.h>
@implementation NSEnvironmentSceneSpecification
- (id)init { return [super init]; }
- (signed char)isAppKitSubclass { return 1; }
- (NSArray *)defaultExtensions { /* TODO: Return the environment extension once FrontBoard is linked. */ return @[]; }
@end
