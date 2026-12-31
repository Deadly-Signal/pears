// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSUserDefaults.h>

@protocol NSDefaultChangeObserver <NSObject>
@optional
- (void)defaults:(NSUserDefaults *)defaults didChangeKeys:(NSArray *)keys;
@end

@interface NSObservableDefaults : NSUserDefaults {
@private
    NSMutableDictionary *_keyTargetDict;
    id<NSDefaultChangeObserver> _observer;
}
@property (weak) id<NSDefaultChangeObserver> observer;
- (void)addTarget:(id)target action:(SEL)action forKey:(id)key;
- (void)removeTarget:(id)target action:(SEL)action forKey:(id)key;
- (void)setObject:(id)object forKey:(id)key inDomain:(id)domain;
@end

@interface NSOsPDefaults : NSObservableDefaults
+ (instancetype)sharedInstance;
@end

@interface NSSynchronizedDefaults : NSObservableDefaults
+ (instancetype)sharedInstance;
- (id)valueForKey:(id)key;
- (void)addSynchronizedKeys:(id)keys;
- (void)removeSynchronizedKeys:(id)keys;
- (void)setSynchronizationEnabled:(BOOL)enabled forKey:(id)key;
- (BOOL)isSynchronizationEnabledForKey:(id)key;
- (BOOL)canSynchronizeConfiguration;
- (id)enabledKeys;
- (void)notifyEnabledKeysChanged;
@end
