// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSSliderAccessory;
@class NSSlider;

typedef void (^NSSliderAccessoryActionHandler)(NSSliderAccessory *accessory);

@interface NSSliderAccessoryBehavior : NSObject <NSCoding, NSCopying>
+ (instancetype)automaticBehavior;
+ (instancetype)continuousBehavior;
+ (instancetype)valueStepBehavior;
+ (instancetype)valueResetBehavior;
+ (instancetype)behaviorWithHandler:(NSSliderAccessoryActionHandler)handler;
+ (instancetype)behaviorWithTarget:(id)target action:(SEL)action;
+ (instancetype)rangedBehavior;
+ (instancetype)breakpointBehavior;
+ (instancetype)valueDeltaBehavior:(double)delta;
+ (instancetype)actionBehaviorWithTarget:(id)target action:(SEL)action;
- (BOOL)repeatsOnLongPressForAccessory:(NSSliderAccessory *)accessory;
- (void)handleAction:(id)action;
- (void)performActionForAccessory:(NSSliderAccessory *)accessory;
- (void)performAction:(id)action;
- (void)encodeWithCoder:(id)coder;
- (instancetype)initWithCoder:(id)coder;
@end
