// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimationManager.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSThread.h>
#import <objc/runtime.h>

static char NSAnimationManagerInstanceKey;

@interface NSAnimationManagerRecord : NSObject
@property (nonatomic, weak) id object;
@property (nonatomic, copy) NSString *keyPath;
@property (nonatomic, strong) id animation;
@property (nonatomic, strong) id targetValue;
@property (nonatomic) BOOL removed;
@end
@implementation NSAnimationManagerRecord
@end

@implementation NSAnimationManager

+ (instancetype)currentAnimationManager
{
    NSMutableDictionary *threadDictionary = NSThread.currentThread.threadDictionary;
    NSAnimationManager *manager = threadDictionary[@"NSAnimationManager"];
    if (manager == nil) {
        manager = [[self alloc] init];
        threadDictionary[@"NSAnimationManager"] = manager;
    }
    return manager;
}

- (instancetype)init
{
    self = [super init];
    if (self != nil)
        _pendingStartAnimations = [[NSMutableArray alloc] init];
    return self;
}

+ (void)performAnimations:(id)animations
{
    if (animations != nil)
        ((void (^)(void))animations)();
    // TODO: Coordinate grouped property changes with registered records once
    // NSAnimationContext supplies timing and interpolation semantics.
}

+ (void)observeValueForKeyPath:(id)path ofObject:(id)object change:(id)change context:(void *)context
{
    (void)path;
    (void)object;
    (void)change;
    (void)context;
}

- (NSMutableArray *)_records
{
    NSMutableArray *records = objc_getAssociatedObject(self, &NSAnimationManagerInstanceKey);
    if (records == nil) {
        records = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(self, &NSAnimationManagerInstanceKey, records,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return records;
}

- (id)animationForObject:(id)object keyPath:(id)path
{
    for (NSAnimationManagerRecord *record in [self _records]) {
        if (!record.removed && record.object == object && [record.keyPath isEqual:path])
            return record.animation;
    }
    return nil;
}

- (signed char)hasAnimationForObject:(id)object keyPath:(id)path
{
    return [self animationForObject:object keyPath:path] != nil;
}

- (void)setTargetValue:(id)value forObject:(id)object keyPath:(id)path animation:(id)animation
{
    [self setTargetValue:value forObject:object keyPath:path animation:animation options:0];
}

- (void)setTargetValue:(id)value forObject:(id)object keyPath:(id)path animation:(id)animation
               options:(long long)options
{
    (void)options;
    if (object == nil || path == nil)
        return;
    NSMutableArray *records = [self _records];
    NSAnimationManagerRecord *record = nil;
    for (NSAnimationManagerRecord *candidate in records) {
        if (candidate.object == object && [candidate.keyPath isEqual:path]) {
            record = candidate;
            break;
        }
    }
    if (record == nil) {
        record = [[NSAnimationManagerRecord alloc] init];
        record.object = object;
        record.keyPath = path;
        [records addObject:record];
    }
    record.animation = animation;
    record.targetValue = value;
    record.removed = NO;
}

- (id)targetValueForObject:(id)object keyPath:(id)path
{
    for (NSAnimationManagerRecord *record in [self _records]) {
        if (record.object == object && [record.keyPath isEqual:path])
            return record.targetValue;
    }
    return nil;
}

- (void)interruptAnimationsForObject:(id)object keyPath:(id)path
{
    [self removeAnimationsForObject:object keyPath:path finished:NO];
}

- (void)removeAllAnimationsForObject:(id)object
{
    NSMutableArray *records = [self _records];
    NSIndexSet *matches = [records indexesOfObjectsPassingTest:^BOOL(NSAnimationManagerRecord *record,
                                                                       NSUInteger index, BOOL *stop) {
        (void)index;
        (void)stop;
        return record.object == object;
    }];
    [records removeObjectsAtIndexes:matches];
}

- (void)removeAnimationsForObject:(id)object keyPath:(id)path
{
    [self removeAnimationsForObject:object keyPath:path finished:YES];
}

- (void)removeAnimationsForObject:(id)object keyPath:(id)path finished:(signed char)finished
{
    (void)finished;
    NSMutableArray *records = [self _records];
    NSIndexSet *matches = [records indexesOfObjectsPassingTest:^BOOL(NSAnimationManagerRecord *record,
                                                                       NSUInteger index, BOOL *stop) {
        (void)index;
        (void)stop;
        return record.object == object && [record.keyPath isEqual:path];
    }];
    [records removeObjectsAtIndexes:matches];
    // TODO: Notify an animation's delegate on removal only after its exact
    // finished/interrupted callback contract is implemented.
}

- (void)dealloc
{
    [_pendingStartAnimations removeAllObjects];
}
@end
