// SPDX-License-Identifier: MIT
#import <AppKit/NSObservableDefaults.h>
#import <Foundation/NSMutableSet.h>
#import <objc/runtime.h>

@interface NSObservableDefaults (PearsSynchronizedDefaultsPrivate)
- (instancetype)_initWithSuiteName:(id)name container:(id)container;
- (void)_sendActionsForKeys:(id)keys values:(id)values;
@end

static NSSynchronizedDefaults *PearsSynchronizedDefaults;
static char PearsSynchronizedEnabledKeys;

@implementation NSSynchronizedDefaults
// Synchronization state remains process-local until the system cross-process
// service is available.
+ (instancetype)sharedInstance
{
    @synchronized(self) {
        if (PearsSynchronizedDefaults == nil)
            PearsSynchronizedDefaults = [[self alloc] init];
        return PearsSynchronizedDefaults;
    }
}
- (instancetype)init
{
    self = [super _initWithSuiteName:nil container:nil];
    if (self != nil)
        objc_setAssociatedObject(self, &PearsSynchronizedEnabledKeys, [NSMutableSet set],
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return self;
}
- (id)enabledKeys { return objc_getAssociatedObject(self, &PearsSynchronizedEnabledKeys) ?: [NSSet set]; }
- (BOOL)isSynchronizationEnabledForKey:(id)key { return [[self enabledKeys] containsObject:key]; }
- (void)setSynchronizationEnabled:(BOOL)enabled forKey:(id)key
{
    if (key == nil)
        return;
    NSMutableSet *keys = objc_getAssociatedObject(self, &PearsSynchronizedEnabledKeys);
    if (enabled) [keys addObject:key]; else [keys removeObject:key];
}
- (void)addSynchronizedKeys:(id)keys { [objc_getAssociatedObject(self, &PearsSynchronizedEnabledKeys) addObjectsFromArray:keys]; }
- (void)removeSynchronizedKeys:(id)keys { [objc_getAssociatedObject(self, &PearsSynchronizedEnabledKeys) minusSet:[NSSet setWithArray:keys]]; }
- (id)valueForKey:(id)key { return [self objectForKey:key]; }
- (BOOL)canSynchronizeConfiguration { return YES; }
- (void)notifyEnabledKeysChanged { [self _sendActionsForKeys:@[@"enabledKeys"] values:@{}]; }
@end
