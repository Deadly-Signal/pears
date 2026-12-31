// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

@class NSMutableArray;

@interface NSAnimationManager : NSObject {
@private
    NSMutableArray *_pendingStartAnimations;
}
+ (instancetype)currentAnimationManager;
+ (void)performAnimations:(id)animations;
+ (void)observeValueForKeyPath:(id)path ofObject:(id)object change:(id)change context:(void *)context;
- (id)animationForObject:(id)object keyPath:(id)path;
- (signed char)hasAnimationForObject:(id)object keyPath:(id)path;
- (void)interruptAnimationsForObject:(id)object keyPath:(id)path;
- (void)removeAllAnimationsForObject:(id)object;
- (void)removeAnimationsForObject:(id)object keyPath:(id)path;
- (void)removeAnimationsForObject:(id)object keyPath:(id)path finished:(signed char)finished;
- (id)targetValueForObject:(id)object keyPath:(id)path;
- (void)setTargetValue:(id)value forObject:(id)object keyPath:(id)path animation:(id)animation;
- (void)setTargetValue:(id)value forObject:(id)object keyPath:(id)path animation:(id)animation options:(long long)options;
@end
