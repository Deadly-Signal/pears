// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>
@class NSColor;
@interface NSTintConfiguration : NSObject <NSCopying, NSSecureCoding> {
@private signed char _allowsAccentOverride;
@private long long _type;
@private NSColor *_tintColor;
}
+ (BOOL)supportsSecureCoding;
+ (instancetype)defaultTintConfiguration;
+ (instancetype)monochromeTintConfiguration;
+ (instancetype)tintConfigurationWithFixedColor:(NSColor *)color;
+ (instancetype)tintConfigurationWithPreferredColor:(NSColor *)color;
@property (readonly) NSColor *baseTintColor;
@property (readonly) NSColor *equivalentContentTintColor;
@property (readonly) signed char adaptsToUserAccentColor;
- (NSColor *)_sidebarRowTintColorForSelectedRow:(signed char)selected wantsSolarium:(signed char)solarium contentType:(long long)type;
@end
