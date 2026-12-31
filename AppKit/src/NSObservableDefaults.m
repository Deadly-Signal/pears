// SPDX-License-Identifier: MIT
#import <AppKit/NSObservableDefaults.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

@implementation NSObservableDefaults
- (instancetype)_initWithSuiteName:(id)name container:(id)container
{
    self = [super initWithSuiteName:name];
    if (self != nil)
        _keyTargetDict = [NSMutableDictionary dictionary];
    (void)container;
    return self;
}
- (id<NSDefaultChangeObserver>)observer { return _observer; }
- (void)setObserver:(id<NSDefaultChangeObserver>)observer { _observer = observer; }
- (id)_keyTargetDictionary
{
    if (_keyTargetDict == nil)
        _keyTargetDict = [NSMutableDictionary dictionary];
    return _keyTargetDict;
}
- (id)_ignoredKeys { return @[]; }
- (void)addTarget:(id)target action:(SEL)action forKey:(id)key
{
    if (target == nil || key == nil || action == NULL)
        return;
    NSMutableArray *records = [self _keyTargetDictionary][key];
    if (records == nil) {
        records = [NSMutableArray array];
        [self _keyTargetDictionary][key] = records;
    }
    [records addObject:@[target, NSStringFromSelector(action)]];
}
- (void)removeTarget:(id)target action:(SEL)action forKey:(id)key
{
    NSMutableArray *records = [self _keyTargetDictionary][key];
    NSString *selector = action == NULL ? nil : NSStringFromSelector(action);
    for (id record in [records copy])
        if (record[0] == target && (selector == nil || [record[1] isEqual:selector]))
            [records removeObject:record];
}
- (void)_removeTarget:(id)target action:(SEL)action fromTargetArray:(id)array
{
    for (id record in [array copy])
        if (record[0] == target && [record[1] isEqual:NSStringFromSelector(action)])
            [array removeObject:record];
}
- (void)_sendActionsForKeys:(id)keys values:(id)values
{
    (void)values;
    for (id key in keys) {
        for (id record in [[self _keyTargetDictionary][key] copy]) {
            id target = record[0];
            SEL action = NSSelectorFromString(record[1]);
            if ([target respondsToSelector:action])
                ((void (*)(id, SEL, id))objc_msgSend)(target, action, self);
        }
    }
    id observer = _observer;
    if ([observer respondsToSelector:@selector(defaults:didChangeKeys:)])
        [observer defaults:self didChangeKeys:keys];
}
- (void)_notifyObserversOfChangeFromValuesForKeys:(id)oldValues toValuesForKeys:(id)newValues
{
    NSMutableArray *changed = [NSMutableArray array];
    for (id key in oldValues)
        if (oldValues[key] != newValues[key] && ![oldValues[key] isEqual:newValues[key]])
            [changed addObject:key];
    for (id key in newValues)
        if (oldValues[key] == nil)
            [changed addObject:key];
    [self _sendActionsForKeys:changed values:newValues];
}
- (void)setObject:(id)object forKey:(id)key
{
    if (![key isKindOfClass:[NSString class]])
        return;
    id old = [self objectForKey:key];
    [super setObject:object forKey:key];
    id now = [self objectForKey:key];
    if (old != now && ![old isEqual:now])
        [self _sendActionsForKeys:@[key] values:@{key: now ?: [NSNull null]}];
}
- (void)setObject:(id)object forKey:(id)key inDomain:(id)domain
{
    // NSUserDefaults has no public domain-targeted setter. Refuse a named
    // domain rather than silently writing into the receiver's suite.
    if (domain != nil)
        return;
    [self setObject:object forKey:key];
}
- (void)removeObjectForKey:(NSString *)key
{
    if (![key isKindOfClass:[NSString class]])
        return;
    id old = [self objectForKey:key];
    [super removeObjectForKey:key];
    if (old != nil)
        [self _sendActionsForKeys:@[key] values:@{}];
}
- (void)registerDefaults:(NSDictionary *)registrationDictionary
{
    if (![registrationDictionary isKindOfClass:[NSDictionary class]])
        return;
    NSMutableDictionary *changedValues = [NSMutableDictionary dictionary];
    for (id key in registrationDictionary) {
        id old = [self objectForKey:key];
        id value = registrationDictionary[key];
        if (old == nil && value != nil)
            changedValues[key] = value;
    }
    [super registerDefaults:registrationDictionary];
    if (changedValues.count != 0)
        [self _sendActionsForKeys:changedValues.allKeys values:changedValues];
}
@end
