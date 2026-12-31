// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@interface NSScrollEdgeEffectStyle : NSObject
+ (instancetype)automaticStyle;
+ (instancetype)softStyle;
+ (instancetype)hardStyle;
+ (instancetype)fromAccessoryBarBackgroundValue:(unsigned long long)value;
@property (nonatomic, readonly) unsigned long long _equivalentAccessoryBarBackgroundValue;
@end
