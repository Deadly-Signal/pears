// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSPredicate.h>
#import <objc/runtime.h>

static char PearsObjectControllerEntityKey;
static char PearsObjectControllerPredicateKey;
static char PearsObjectControllerAutoPrepareKey;
static char PearsObjectControllerEditableKey;
static char PearsObjectControllerCannotAddKey;
static char PearsObjectControllerCannotRemoveKey;

@implementation NSObjectController
// TODO: Add Core Data fetch/managed-proxy support when the Core Data framework is present.
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _objectClass = [NSObject class];
        _contentObjectArray = @[];
        objc_setAssociatedObject(self, &PearsObjectControllerEditableKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsObjectControllerAutoPrepareKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return self;
}
- (instancetype)initWithContent:(id)content
{
    self = [self init];
    if (self != nil)
        self.content = content;
    return self;
}
- (id)content { return _content; }
- (void)setContent:(id)value
{
    _content = value;
    _contentObjectArray = [value isKindOfClass:[NSArray class]] ? value :
        (value == nil ? @[] : @[ value ]);
}
- (id)contentObject
{
    return [_content isKindOfClass:[NSArray class]] ? [_content firstObject] : _content;
}
- (id)selection { return self.contentObject; }
- (NSArray *)selectedObjects
{
    id object = self.contentObject;
    return object == nil ? @[] : @[ object ];
}
- (NSString *)entityName { return objc_getAssociatedObject(self, &PearsObjectControllerEntityKey); }
- (void)setEntityName:(NSString *)name
{
    objc_setAssociatedObject(self, &PearsObjectControllerEntityKey, [name copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSPredicate *)fetchPredicate { return objc_getAssociatedObject(self, &PearsObjectControllerPredicateKey); }
- (void)setFetchPredicate:(NSPredicate *)predicate
{
    objc_setAssociatedObject(self, &PearsObjectControllerPredicateKey, predicate,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (Class)objectClass { return _objectClass ?: [NSObject class]; }
- (void)setObjectClass:(Class)value { _objectClass = value ?: [NSObject class]; }
- (BOOL)isEditable { return [objc_getAssociatedObject(self, &PearsObjectControllerEditableKey) boolValue]; }
- (void)setEditable:(BOOL)value { objc_setAssociatedObject(self, &PearsObjectControllerEditableKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)automaticallyPreparesContent { return [objc_getAssociatedObject(self, &PearsObjectControllerAutoPrepareKey) boolValue]; }
- (void)setAutomaticallyPreparesContent:(BOOL)value { objc_setAssociatedObject(self, &PearsObjectControllerAutoPrepareKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)canAdd { return self.isEditable && ![objc_getAssociatedObject(self, &PearsObjectControllerCannotAddKey) boolValue]; }
- (BOOL)canRemove { return self.isEditable && self.contentObject != nil && ![objc_getAssociatedObject(self, &PearsObjectControllerCannotRemoveKey) boolValue]; }
- (id)newObject { return [[self.objectClass alloc] init]; }
- (void)prepareContent
{
    if (_content == nil)
        self.content = [self newObject];
}
- (void)addObject:(id)object
{
    if (![self canAdd] || object == nil)
        return;
    if ([_content isKindOfClass:[NSMutableArray class]]) {
        [_content addObject:object];
    } else if ([_content isKindOfClass:[NSArray class]]) {
        self.content = [_content arrayByAddingObject:object];
    } else {
        self.content = object;
    }
}
- (void)removeObject:(id)object
{
    if (!self.canRemove || object == nil)
        return;
    if ([_content isKindOfClass:[NSMutableArray class]])
        [_content removeObject:object];
    else if ([_content isKindOfClass:[NSArray class]]) {
        NSMutableArray *copy = [_content mutableCopy];
        [copy removeObject:object];
        self.content = copy;
    }
    else if (_content == object)
        self.content = nil;
}
- (void)add:(id)sender { (void)sender; [self addObject:[self newObject]]; }
- (void)remove:(id)sender { (void)sender; [self removeObject:self.contentObject]; }
@end
