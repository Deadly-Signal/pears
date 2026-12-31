// SPDX-License-Identifier: MIT
#import <AppKit/NSEnvironmentSceneExtension.h>
#import <Foundation/NSArray.h>
@implementation NSEnvironmentSceneExtension
+ (signed char)propagateToSceneWithDefinition:(id)definition { (void)definition; return 1; }
+ (id)clientComponents { return @[]; }
+ (id)clientSettingsExtensions { return @[]; }
+ (id)hostComponents { return @[]; }
+ (id)settingsExtensions { return @[]; }
- (id)init { return [super init]; }
@end
