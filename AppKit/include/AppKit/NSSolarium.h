// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@interface _NSSolarium : NSObject
+ (BOOL)isEnabled;
+ (BOOL)isEnabledIgnoringCompatibility;
@end
