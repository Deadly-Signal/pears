// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
@interface _NSCGEventBuffer : NSObject
@property(getter=isEnabled) signed char enabled;
@property unsigned long long eventMask;
@property long long maxEventCount;
- (id)drainEvents:(char *)events;
- (void)setDispatchQueue:(id)queue block:(void (^)(void))block;
@end
