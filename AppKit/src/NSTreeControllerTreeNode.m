// SPDX-License-Identifier: MIT
#import <AppKit/NSTreeController.h>
#import <Foundation/NSFoundationExtras.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@class NSException;

@interface NSTreeNode (NSTreeControllerDetach)
- (void)_detachFromParent;
- (void)observeValueForKeyPath:(id)path ofObject:(id)object change:(id)change
    context:(void *)context;
@end

@interface NSObject (NSTreeControllerKVO)
- (void)addObserver:(id)observer forKeyPath:(NSString *)keyPath
    options:(NSUInteger)options context:(void *)context;
- (void)removeObserver:(id)observer forKeyPath:(NSString *)keyPath
    context:(void *)context;
- (NSUInteger)unsignedIntegerValue;
@end

@interface NSTreeControllerTreeNode : NSTreeNode {
@private
    NSString *_childrenKeyPath;
    NSString *_leafKeyPath;
    NSString *_countKeyPath;
    NSTreeController *_treeController;
    struct {
        unsigned int _observingIsSetup:1;
        unsigned int _isUpdatingChildNodes:1;
        unsigned int _observingRepresentedObjectChildren:1;
        unsigned int reserved:29;
    } _NSTreeControllerTreeNodeFlags;
}
- (instancetype)initWithRepresentedObject:(id)object treeController:(NSTreeController *)controller;
- (void)insertObject:(id)object inSubNodesAtIndex:(NSUInteger)index;
- (void)removeObjectFromSubNodesAtIndex:(NSUInteger)index;
- (void)_removeSubNodesAtIndexes:(id)indexes;
- (void)updateChildNodesForKeyPath:(id)path affectedIndexPaths:(id)paths;
@end

static void *NSTreeControllerTreeNodeObservationContext =
    &NSTreeControllerTreeNodeObservationContext;

@implementation NSTreeControllerTreeNode

- (instancetype)initWithRepresentedObject:(id)object treeController:(NSTreeController *)controller
{
    self = [super initWithRepresentedObject:object];
    if (self != nil) {
        _treeController = controller;
        _childrenKeyPath = [controller.childrenKeyPath copy];
        _leafKeyPath = [controller.leafKeyPath copy];
        _countKeyPath = [controller.countKeyPath copy];
        [self _configureObservingWithOption:3];
    }
    return self;
}

- (NSString *)childrenKeyPath { return _childrenKeyPath; }
- (NSString *)leafKeyPath { return _leafKeyPath; }
- (NSString *)countKeyPath { return _countKeyPath; }
- (NSUInteger)countOfSubNodes
{
    if (_countKeyPath != nil) {
        id count = [_representedObject valueForKeyPath:_countKeyPath];
        if ([count respondsToSelector:@selector(unsignedIntegerValue)])
            return [count unsignedIntegerValue];
    }
    if (_childrenKeyPath == nil)
        return [super countOfSubNodes];
    id children = [_representedObject valueForKeyPath:_childrenKeyPath];
    return [children respondsToSelector:@selector(count)] ? [children count] : 0;
}
- (signed char)isLeaf
{
    if (_leafKeyPath != nil)
        return [[_representedObject valueForKeyPath:_leafKeyPath] boolValue];
    return self.countOfSubNodes == 0;
}
- (void)willAccessChildNodes
{
    if (_childrenKeyPath == nil ||
        _NSTreeControllerTreeNodeFlags._isUpdatingChildNodes)
        return;
    [self updateChildNodesForKeyPath:_childrenKeyPath affectedIndexPaths:nil];
}
- (void)_setupObserving
{
    if (_NSTreeControllerTreeNodeFlags._observingIsSetup)
        return;
    [self _configureObservingWithOption:3];
}
- (void)_tearDownObserving
{
    if (!_NSTreeControllerTreeNodeFlags._observingIsSetup)
        return;
    if (_representedObject != nil) {
        for (NSString *path in @[_childrenKeyPath ?: @"",
                                  _leafKeyPath ?: @"",
                                  _countKeyPath ?: @""]) {
            if (path.length == 0)
                continue;
            @try {
                [_representedObject removeObserver:self forKeyPath:path
                    context:NSTreeControllerTreeNodeObservationContext];
            } @catch (__unused NSException *exception) {
                // A model can remove a key path while it is being replaced.
            }
        }
    }
    _NSTreeControllerTreeNodeFlags._observingIsSetup = 0;
    _NSTreeControllerTreeNodeFlags._observingRepresentedObjectChildren = 0;
}
- (void)_configureObservingWithOption:(NSUInteger)option
{
    if (_representedObject == nil || _NSTreeControllerTreeNodeFlags._observingIsSetup)
        return;
    for (NSString *path in @[_childrenKeyPath ?: @"",
                              _leafKeyPath ?: @"",
                              _countKeyPath ?: @""]) {
        if (path.length == 0)
            continue;
        @try {
            [_representedObject addObserver:self forKeyPath:path options:option
                context:NSTreeControllerTreeNodeObservationContext];
            if ([path isEqual:_childrenKeyPath])
                _NSTreeControllerTreeNodeFlags._observingRepresentedObjectChildren = 1;
        } @catch (__unused NSException *exception) {
            // Some model objects expose computed keys without KVO compliance.
        }
    }
    _NSTreeControllerTreeNodeFlags._observingIsSetup = 1;
}
- (void)_configureObservingForChildNodesWithOption:(NSUInteger)option
{
    [self _configureObservingWithOption:option];
}
- (long long)_leafState { return self.isLeaf; }
- (void)insertObject:(id)object inSubNodesAtIndex:(NSUInteger)index
{
    [super insertObject:object inSubNodesAtIndex:index];
}
- (void)removeObjectFromSubNodesAtIndex:(NSUInteger)index
{
    [super removeObjectFromSubNodesAtIndex:index];
}
- (void)_removeSubNodesAtIndexes:(id)indexes { [self removeSubNodesAtIndexes:indexes]; }
- (void)updateChildNodesForKeyPath:(id)path affectedIndexPaths:(id)paths
{
    (void)path;
    (void)paths;
    if (_childrenKeyPath == nil || _representedObject == nil ||
        _NSTreeControllerTreeNodeFlags._isUpdatingChildNodes)
        return;
    id modelChildren = [_representedObject valueForKeyPath:_childrenKeyPath];
    if (![modelChildren respondsToSelector:@selector(count)] ||
        ![modelChildren respondsToSelector:@selector(objectAtIndex:)])
        modelChildren = @[];
    _NSTreeControllerTreeNodeFlags._isUpdatingChildNodes = 1;
    NSUInteger wantedCount = [modelChildren count];
    NSMutableArray *oldNodes = [NSMutableArray arrayWithArray:_childNodes];
    NSMutableArray *orderedNodes = [NSMutableArray arrayWithCapacity:wantedCount];
    for (NSUInteger index = 0; index < wantedCount; index++) {
        id childObject = [modelChildren objectAtIndex:index];
        NSUInteger match = NSNotFound;
        for (NSUInteger oldIndex = 0; oldIndex < oldNodes.count; oldIndex++) {
            NSTreeNode *candidate = oldNodes[oldIndex];
            if (candidate.representedObject == childObject) {
                match = oldIndex;
                break;
            }
        }
        NSTreeNode *node;
        if (match != NSNotFound) {
            node = oldNodes[match];
            [oldNodes removeObjectAtIndex:match];
        } else {
            node = [_treeController createChildNodeForRepresentedObject:childObject];
        }
        [orderedNodes addObject:node];
    }
    for (NSTreeNode *node in oldNodes)
        [node _detachFromParent];
    [_childNodes removeAllObjects];
    for (NSTreeNode *node in orderedNodes) {
        [node _detachFromParent];
        [_childNodes addObject:node];
        node->_parentNode = self;
    }
    _NSTreeControllerTreeNodeFlags._isUpdatingChildNodes = 0;
}
- (void)setRepresentedObject:(id)object
{
    [self _tearDownObserving];
    _representedObject = object;
    [self _configureObservingWithOption:3];
    [self updateChildNodesForKeyPath:_childrenKeyPath affectedIndexPaths:nil];
}
- (void)observeValueForKeyPath:(id)path ofObject:(id)object change:(id)change context:(void *)context
{
    (void)object;
    (void)change;
    if (context != NSTreeControllerTreeNodeObservationContext)
    {
        [super observeValueForKeyPath:path ofObject:object change:change
            context:context];
        return;
    }
    if ([path isEqual:_childrenKeyPath])
        [self updateChildNodesForKeyPath:path affectedIndexPaths:nil];
    else if ([path isEqual:_leafKeyPath] || [path isEqual:_countKeyPath])
        [self willAccessChildNodes];
}
- (void)dealloc
{
    [self _tearDownObserving];
}

@end
