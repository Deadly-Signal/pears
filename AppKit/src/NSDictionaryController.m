// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>

static char PearsDictionaryInitialKey;
static char PearsDictionaryInitialValue;
static char PearsDictionaryIncludedKeys;
static char PearsDictionaryExcludedKeys;
static char PearsDictionaryLocalizedKeys;
static char PearsDictionaryLocalizedTable;
static char PearsDictionaryDeepCopies;

@implementation NSDictionaryController
// TODO: Load localized key tables through NSBundle once its resource lookup API is available.
- (NSString *)initialKey { return objc_getAssociatedObject(self, &PearsDictionaryInitialKey); }
- (void)setInitialKey:(NSString *)value { objc_setAssociatedObject(self, &PearsDictionaryInitialKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)initialValue { return objc_getAssociatedObject(self, &PearsDictionaryInitialValue); }
- (void)setInitialValue:(id)value { objc_setAssociatedObject(self, &PearsDictionaryInitialValue, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSArray *)includedKeys { return objc_getAssociatedObject(self, &PearsDictionaryIncludedKeys); }
- (void)setIncludedKeys:(NSArray *)value { objc_setAssociatedObject(self, &PearsDictionaryIncludedKeys, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self rearrangeObjects]; }
- (NSArray *)excludedKeys { return objc_getAssociatedObject(self, &PearsDictionaryExcludedKeys); }
- (void)setExcludedKeys:(NSArray *)value { objc_setAssociatedObject(self, &PearsDictionaryExcludedKeys, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self rearrangeObjects]; }
- (NSDictionary *)localizedKeyDictionary { return objc_getAssociatedObject(self, &PearsDictionaryLocalizedKeys) ?: @{}; }
- (void)setLocalizedKeyDictionary:(NSDictionary *)value { objc_setAssociatedObject(self, &PearsDictionaryLocalizedKeys, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSString *)localizedKeyTable { return objc_getAssociatedObject(self, &PearsDictionaryLocalizedTable); }
- (void)setLocalizedKeyTable:(NSString *)value { objc_setAssociatedObject(self, &PearsDictionaryLocalizedTable, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)deepCopiesValues { return [objc_getAssociatedObject(self, &PearsDictionaryDeepCopies) boolValue]; }
- (void)setDeepCopiesValues:(BOOL)value { objc_setAssociatedObject(self, &PearsDictionaryDeepCopies, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)content { return _contentDictionary ?: [super content]; }
- (void)setContent:(id)value
{
    _contentDictionary = [value isKindOfClass:[NSDictionary class]] ? value : nil;
    NSMutableArray *pairs = [NSMutableArray array];
    if ([_contentDictionary isKindOfClass:[NSDictionary class]]) {
        for (id key in _contentDictionary) {
            NSDictionaryControllerKeyValuePair *pair = [NSDictionaryControllerKeyValuePair new];
            pair.key = [key description];
            pair.value = _contentDictionary[key];
            pair.localizedKey = self.localizedKeyDictionary[pair.key] ?: pair.key;
            [pairs addObject:pair];
        }
    }
    [super setContent:pairs];
    [self rearrangeObjects];
}
- (id)newObject
{
    NSDictionaryControllerKeyValuePair *pair = [NSDictionaryControllerKeyValuePair new];
    pair.key = self.initialKey ?: @"";
    pair.value = self.initialValue;
    pair.localizedKey = self.localizedKeyDictionary[pair.key] ?: pair.key;
    return pair;
}
- (NSArray *)arrangeObjects:(NSArray *)objects
{
    NSMutableArray *result = [NSMutableArray array];
    for (id object in objects) {
        if (![object respondsToSelector:@selector(key)])
            continue;
        id key = [object key];
        if (self.includedKeys.count && ![self.includedKeys containsObject:key])
            continue;
        if ([self.excludedKeys containsObject:key])
            continue;
        [result addObject:object];
    }
    return [super arrangeObjects:result];
}
- (BOOL)canRemove { return self.isEditable && self.selectedObjects.count != 0; }
- (void)addObject:(id)object
{
    if (![object isKindOfClass:[NSDictionaryControllerKeyValuePair class]])
        return;
    NSMutableDictionary *dictionary = [_contentDictionary mutableCopy] ?: [NSMutableDictionary dictionary];
    id key = [object key];
    if (key == nil || [key length] == 0)
        return;
    dictionary[key] = [object value] ?: [NSNull null];
    [self setContent:dictionary];
}
- (void)removeObject:(id)object
{
    if (!self.isEditable || object == nil)
        return;
    id key = [object respondsToSelector:@selector(key)] ? [object key] : nil;
    NSMutableDictionary *dictionary = [_contentDictionary mutableCopy];
    if (key != nil)
        [dictionary removeObjectForKey:key];
    [self setContent:dictionary];
}
@end
