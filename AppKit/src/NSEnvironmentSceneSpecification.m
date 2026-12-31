// SPDX-License-Identifier: MIT
#import <AppKit/NSEnvironmentSceneSpecification.h>
#import <AppKit/NSEnvironmentSceneExtension.h>
#import <Foundation/NSArray.h>
@implementation NSEnvironmentSceneSpecification
- (id)init { return [super init]; }
- (signed char)isAppKitSubclass { return 1; }
- (NSArray *)defaultExtensions { return @[ [NSEnvironmentSceneExtension class] ]; }
@end
