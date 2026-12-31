// SPDX-License-Identifier: MIT
#import <AppKit/NSTreeController.h>
#import <Foundation/NSFoundationExtras.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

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

@implementation NSTreeControllerTreeNode

- (instancetype)initWithRepresentedObject:(id)object treeController:(NSTreeController *)controller
{
    self = [super initWithRepresentedObject:object];
    if (self != nil) {
        _treeController = controller;
        _childrenKeyPath = [controller.childrenKeyPath copy];
        _leafKeyPath = [controller.leafKeyPath copy];
        _countKeyPath = [controller.countKeyPath copy];
    }
    return self;
}

- (NSString *)childrenKeyPath { return _childrenKeyPath; }
- (NSString *)leafKeyPath { return _leafKeyPath; }
- (NSString *)countKeyPath { return _countKeyPath; }
- (NSUInteger)countOfSubNodes
{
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
- (void)willAccessChildNodes { }
- (void)_setupObserving { _NSTreeControllerTreeNodeFlags._observingIsSetup = 1; }
- (void)_tearDownObserving { _NSTreeControllerTreeNodeFlags._observingIsSetup = 0; }
- (void)_configureObservingWithOption:(NSUInteger)option
{
    (void)option;
    // TODO: Register KVO for the represented object and configured key paths.
}
- (void)_configureObservingForChildNodesWithOption:(NSUInteger)option
{
    (void)option;
    // TODO: Observe model child collection changes and update tree proxies.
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
    (void)path; (void)paths;
    // TODO: Reconcile affected model children with the tree-node cache.
}
- (void)setRepresentedObject:(id)object { _representedObject = object; }
- (void)observeValueForKeyPath:(id)path ofObject:(id)object change:(id)change context:(void *)context
{
    (void)path; (void)object; (void)change; (void)context;
}

@end
