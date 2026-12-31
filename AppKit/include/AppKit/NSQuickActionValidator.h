// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@class NSMutableSet, NSSet;
@interface _NSQuickActionValidator : NSObject {
@private
    id _observer;
    NSMutableSet *_activeValidations;
    id _autovalidationScheduler;
    id _itemSource;
    NSSet *_unvalidatedQuickActions;
    NSMutableSet *_validQuickActions;
}
+ (instancetype)validatorWithObserver:(id)observer;
- (instancetype)initWithObserver:(id)observer;
- (void)cancel;
- (void)scheduleAutovalidation;
@property (nonatomic, retain) id itemSource;
@property (nonatomic, copy) NSSet *unvalidatedQuickActions;
@property (nonatomic, readonly, copy) NSSet *validQuickActions;
@end
