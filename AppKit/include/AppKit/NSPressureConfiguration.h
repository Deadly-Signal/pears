// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
NS_ASSUME_NONNULL_BEGIN
typedef NS_ENUM(NSInteger, NSPressureBehavior) {
    NSPressureBehaviorPrimary = 0,
    NSPressureBehaviorPrimaryDeepClick = 1,
    NSPressureBehaviorPrimaryGeneric = 2,
    NSPressureBehaviorPrimaryClick = 3,
    NSPressureBehaviorPrimaryAccelerator = 4,
    NSPressureBehaviorPrimaryDeepDrag = 5
};
@interface NSPressureConfiguration : NSObject <NSCopying, NSSecureCoding> {
@private NSInteger _pressureBehavior;
}
- (instancetype)initWithPressureBehavior:(NSPressureBehavior)behavior;
@property (readonly) NSPressureBehavior pressureBehavior;
@end
NS_ASSUME_NONNULL_END
