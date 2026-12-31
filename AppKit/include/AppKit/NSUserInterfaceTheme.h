// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@interface NSUserInterfaceTheme : NSObject {
@private
    NSUserInterfaceTheme *_fallbackTheme;
}
+ (instancetype)aquaTheme;
+ (id)guideRulesForThemeName:(id)name;
+ (instancetype)themeNamed:(NSString *)name;
- (instancetype)initWithFallbackTheme:(NSUserInterfaceTheme *)theme;
- (id)name;
- (double)fallbackStandardSpacingForOrientation:(long long)orientation;
- (BOOL)resolvedValue:(double *)value forSymbolicConstant:(id)constant inConstraint:(id)constraint containerView:(id)view;
@end
