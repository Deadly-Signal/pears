// SPDX-License-Identifier: MIT
#import <AppKit/NSEnvironmentSceneExtension.h>
#import <Foundation/NSArray.h>
@implementation NSEnvironmentSceneExtension
+ (signed char)propagateToSceneWithDefinition:(id)definition { (void)definition; return 1; }
+ (id)clientComponents { /* TODO: Supply FrontBoard component registrations. */ return @[]; }
+ (id)clientSettingsExtensions { /* TODO: Supply FrontBoard setting registrations. */ return @[]; }
+ (id)hostComponents { /* TODO: Supply FrontBoard component registrations. */ return @[]; }
+ (id)settingsExtensions { /* TODO: Supply FrontBoard setting registrations. */ return @[]; }
- (id)init { return [super init]; }
@end
