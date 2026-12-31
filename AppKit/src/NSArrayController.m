// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSPredicate.h>
#import <Foundation/NSSortDescriptor.h>
#import <objc/runtime.h>

static char PearsArrayControllerSortKey;
static char PearsArrayControllerFilterKey;
static char PearsArrayControllerFlagsKey;

@implementation NSArrayController
// TODO: Observe nested content-object key paths when the binding/KVO backend is available.
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _selectionIndexes = [NSMutableIndexSet indexSet];
        _objects = [NSMutableArray array];
        _arrangedObjects = @[];
        _arrayControllerFlags._automaticallyRearrangesObjects = 1;
    }
    return self;
}
- (void)_setFlag:(BOOL)value key:(const void *)key
{
    objc_setAssociatedObject(self, key, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (BOOL)_flag:(const void *)key defaultValue:(BOOL)value
{
    id stored = objc_getAssociatedObject(self, key);
    return stored == nil ? value : [stored boolValue];
}
- (NSArray *)arrangedObjects { return _arrangedObjects ?: @[]; }
- (NSArray *)_arrayContent
{
    if ([_content isKindOfClass:[NSArray class]])
        return _content;
    return [_contentObjectArray isKindOfClass:[NSArray class]] ?
        _contentObjectArray : @[];
}
- (NSArray *)sortDescriptors { return objc_getAssociatedObject(self, &PearsArrayControllerSortKey) ?: @[]; }
- (void)setSortDescriptors:(NSArray *)value
{
    objc_setAssociatedObject(self, &PearsArrayControllerSortKey, [value copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self rearrangeObjects];
}
- (NSPredicate *)filterPredicate { return objc_getAssociatedObject(self, &PearsArrayControllerFilterKey); }
- (void)setFilterPredicate:(NSPredicate *)value
{
    objc_setAssociatedObject(self, &PearsArrayControllerFilterKey, value,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self rearrangeObjects];
}
- (BOOL)automaticallyRearrangesObjects { return [self _flag:&PearsArrayControllerFlagsKey defaultValue:YES]; }
- (void)setAutomaticallyRearrangesObjects:(BOOL)value { [self _setFlag:value key:&PearsArrayControllerFlagsKey]; }
- (BOOL)avoidsEmptySelection { return _arrayControllerFlags._avoidsEmptySelection; }
- (void)setAvoidsEmptySelection:(BOOL)value { _arrayControllerFlags._avoidsEmptySelection = value; if (value && _selectionIndexes.count == 0 && self.arrangedObjects.count) [self setSelectionIndex:0]; }
- (BOOL)preservesSelection { return _arrayControllerFlags._preservesSelection; }
- (void)setPreservesSelection:(BOOL)value { _arrayControllerFlags._preservesSelection = value; }
- (BOOL)selectsInsertedObjects { return _arrayControllerFlags._selectsInsertedObjects; }
- (void)setSelectsInsertedObjects:(BOOL)value { _arrayControllerFlags._selectsInsertedObjects = value; }
- (BOOL)alwaysUsesMultipleValuesMarker { return _arrayControllerFlags._alwaysUsesMultipleValuesMarker; }
- (void)setAlwaysUsesMultipleValuesMarker:(BOOL)value { _arrayControllerFlags._alwaysUsesMultipleValuesMarker = value; }
- (BOOL)clearsFilterPredicateOnInsertion { return _arrayControllerFlags._clearsFilterPredicateOnInsertion; }
- (void)setClearsFilterPredicateOnInsertion:(BOOL)value { _arrayControllerFlags._clearsFilterPredicateOnInsertion = value; }
- (NSArray *)arrangeObjects:(NSArray *)objects
{
    NSMutableArray *result = [NSMutableArray array];
    if ([objects isKindOfClass:[NSArray class]]) {
        NSPredicate *predicate = self.filterPredicate;
        for (id object in objects)
            if (predicate == nil || [predicate evaluateWithObject:object])
                [result addObject:object];
    }
    if (self.sortDescriptors.count != 0)
        [result sortUsingDescriptors:self.sortDescriptors];
    return [result copy];
}
- (void)rearrangeObjects
{
    NSArray *previous = self.selectedObjects;
    _arrangedObjects = [self arrangeObjects:[self _arrayContent]];
    NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
    if (self.preservesSelection) {
        for (id object in previous) {
            NSUInteger index = [_arrangedObjects indexOfObjectIdenticalTo:object];
            if (index != NSNotFound)
                [indexes addIndex:index];
        }
    }
    _selectionIndexes = indexes;
    if (self.avoidsEmptySelection && indexes.count == 0 && _arrangedObjects.count)
        [_selectionIndexes addIndex:0];
    _cachedSelectedObjects = nil;
}
- (NSIndexSet *)selectionIndexes { return [_selectionIndexes copy] ?: [NSIndexSet indexSet]; }
- (NSUInteger)selectionIndex { return self.selectionIndexes.firstIndex; }
- (NSArray *)selectedObjects
{
    NSMutableArray *selected = [NSMutableArray array];
    NSIndexSet *indexes = self.selectionIndexes;
    NSUInteger index = indexes.firstIndex;
    while (index != NSNotFound) {
        if (index < self.arrangedObjects.count)
            [selected addObject:self.arrangedObjects[index]];
        index = [indexes indexGreaterThanIndex:index];
    }
    return [selected copy];
}
- (BOOL)setSelectionIndexes:(NSIndexSet *)indexes
{
    NSMutableIndexSet *valid = [NSMutableIndexSet indexSet];
    NSUInteger index = indexes == nil ? NSNotFound : indexes.firstIndex;
    while (index != NSNotFound) {
        if (index < self.arrangedObjects.count)
            [valid addIndex:index];
        index = [indexes indexGreaterThanIndex:index];
    }
    if (valid.count == 0 && self.avoidsEmptySelection && self.arrangedObjects.count)
        [valid addIndex:0];
    _selectionIndexes = valid;
    _cachedSelectedObjects = nil;
    return indexes != nil && valid.count == indexes.count;
}
- (BOOL)setSelectionIndex:(NSUInteger)index
{
    if (index >= self.arrangedObjects.count)
        return NO;
    [_selectionIndexes removeAllIndexes];
    [_selectionIndexes addIndex:index];
    _cachedSelectedObjects = nil;
    return YES;
}
- (BOOL)setSelectedObjects:(NSArray *)objects
{
    NSMutableIndexSet *indexes = [NSMutableIndexSet indexSet];
    for (id object in objects) {
        NSUInteger index = [self.arrangedObjects indexOfObjectIdenticalTo:object];
        if (index != NSNotFound)
            [indexes addIndex:index];
    }
    return [self setSelectionIndexes:indexes];
}
- (BOOL)canInsert { return self.canAdd && !_arrayControllerFlags._explicitlyCannotInsert; }
- (BOOL)canSelectNext { return self.selectionIndex != NSNotFound && self.selectionIndex + 1 < self.arrangedObjects.count; }
- (BOOL)canSelectPrevious { return self.selectionIndex != NSNotFound && self.selectionIndex > 0; }
- (void)addObject:(id)object { [self insertObject:object atArrangedObjectIndex:self.arrangedObjects.count]; }
- (void)addObjects:(NSArray *)objects { for (id object in objects) [self addObject:object]; }
- (void)insertObject:(id)object atArrangedObjectIndex:(NSUInteger)index
{
    if (!self.canInsert || object == nil || index > self.arrangedObjects.count)
        return;
    NSMutableArray *content = [self.content isKindOfClass:[NSArray class]] ?
        [self.content mutableCopy] : [NSMutableArray array];
    NSUInteger contentIndex = content.count;
    if (index < self.arrangedObjects.count) {
        NSUInteger mappedIndex = [content indexOfObjectIdenticalTo:self.arrangedObjects[index]];
        if (mappedIndex != NSNotFound)
            contentIndex = mappedIndex;
    }
    [content insertObject:object atIndex:contentIndex];
    self.content = content;
    [self rearrangeObjects];
    if (self.selectsInsertedObjects) {
        NSUInteger arrangedIndex = [self.arrangedObjects indexOfObjectIdenticalTo:object];
        if (arrangedIndex != NSNotFound)
            [self setSelectionIndex:arrangedIndex];
    }
}
- (void)insertObjects:(NSArray *)objects atArrangedObjectIndexes:(NSIndexSet *)indexes
{
    NSUInteger index = indexes.firstIndex;
    NSUInteger objectIndex = 0;
    while (index != NSNotFound && objectIndex < objects.count) {
        [self insertObject:objects[objectIndex++] atArrangedObjectIndex:index++];
        index = [indexes indexGreaterThanOrEqualToIndex:index];
    }
}
- (void)removeObjectAtArrangedObjectIndex:(NSUInteger)index
{
    if (index >= self.arrangedObjects.count)
        return;
    [self removeObject:self.arrangedObjects[index]];
}
- (void)removeObjectsAtArrangedObjectIndexes:(NSIndexSet *)indexes
{
    NSArray *snapshot = self.arrangedObjects;
    NSUInteger index = indexes.lastIndex;
    while (index != NSNotFound) {
        if (index < snapshot.count)
            [self removeObject:snapshot[index]];
        index = [indexes indexLessThanIndex:index];
    }
}
- (void)removeObjects:(NSArray *)objects
{
    if (![objects isKindOfClass:[NSArray class]] || objects.count == 0)
        return;
    NSMutableArray *content = [self.content isKindOfClass:[NSArray class]] ?
        [self.content mutableCopy] : [NSMutableArray array];
    [content removeObjectsInArray:objects];
    self.content = content;
    [self rearrangeObjects];
}
- (void)removeObject:(id)object
{
    [super removeObject:object];
    if (self.automaticallyRearrangesObjects)
        [self rearrangeObjects];
}
- (void)selectNext:(id)sender { (void)sender; if (self.canSelectNext) [self setSelectionIndex:self.selectionIndex + 1]; }
- (void)selectPrevious:(id)sender { (void)sender; if (self.canSelectPrevious) [self setSelectionIndex:self.selectionIndex - 1]; }
- (void)didChangeArrangementCriteria { [self rearrangeObjects]; }
- (void)setContent:(id)value { [super setContent:value]; if (self.automaticallyRearrangesObjects) [self rearrangeObjects]; }
@end
