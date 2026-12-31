// SPDX-License-Identifier: MIT
#import <AppKit/NSMutableFontCollection.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <objc/runtime.h>

extern char NSFontCollectionStateKey;

static NSMutableDictionary *NSMutableFontCollectionState(NSMutableFontCollection *collection)
{
    NSMutableDictionary *state = objc_getAssociatedObject(collection, &NSFontCollectionStateKey);
    if (state == nil) {
        state = [@{ @"query": @[], @"excluded": @[], @"attributes": @{} } mutableCopy];
        objc_setAssociatedObject(collection, &NSFontCollectionStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSMutableFontCollection
+ (instancetype)fontCollectionWithDescriptors:(NSArray *)descriptors { return [[self alloc] initWithDescriptors:descriptors]; }
+ (instancetype)fontCollectionWithLocale:(id)locale { return [[self alloc] initWithLocale:locale]; }
+ (instancetype)fontCollectionWithAllAvailableDescriptors { return [[self alloc] initWithAllAvailableDescriptors]; }
- (void)setQueryDescriptors:(NSArray *)descriptors
{ [NSMutableFontCollectionState(self) setObject:[descriptors isKindOfClass:[NSArray class]] ? [descriptors copy] : @[] forKey:@"query"]; }
- (void)addQueryForDescriptors:(NSArray *)descriptors
{
    NSMutableArray *query = [[self queryDescriptors] mutableCopy];
    for (id descriptor in descriptors)
        if (![query containsObject:descriptor]) [query addObject:descriptor];
    [self setQueryDescriptors:query];
}
- (void)removeQueryForDescriptors:(NSArray *)descriptors
{
    if (![descriptors isKindOfClass:[NSArray class]]) return;
    NSMutableArray *query = [[self queryDescriptors] mutableCopy];
    [query removeObjectsInArray:descriptors];
    [self setQueryDescriptors:query];
}
- (void)setExclusionDescriptors:(NSArray *)descriptors
{ [NSMutableFontCollectionState(self) setObject:[descriptors isKindOfClass:[NSArray class]] ? [descriptors copy] : @[] forKey:@"excluded"]; }
- (void)setCollectionAttributes:(NSDictionary *)attributes
{ [NSMutableFontCollectionState(self) setObject:[attributes isKindOfClass:[NSDictionary class]] ? [attributes copy] : @{} forKey:@"attributes"]; }
@end
