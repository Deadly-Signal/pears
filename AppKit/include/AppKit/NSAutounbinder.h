// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSProxy.h>
@class NSMutableArray;
@interface NSAutounbinder : NSProxy {
@private
    NSObject *_bindingTarget;
    signed char _isRetainingBindingTarget;
    signed char _isRecordingBindings;
    NSMutableArray *_bindingsToThisObject;
    NSMutableArray *_observancesOfThisObject;
}
- (instancetype)initWithBindingTarget:(id)target;
- (id)bindingTarget;
- (id)_autounbinder;
- (void)retainBindingTargetAndUnbind;
- (void)addBinding:(id)binding fromObject:(id)object;
- (void)addBinding:(id)binding fromObject:(id)object isWeak:(BOOL)weak;
- (void)removeBinding:(id)binding fromObject:(id)object;
@end
