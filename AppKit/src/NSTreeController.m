// SPDX-License-Identifier: MIT
#import <AppKit/NSTreeController.h>
#import <AppKit/NSTreeNode.h>
#import <Foundation/NSFoundationExtras.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSString.h>

@interface NSIndexPath (NSTreeControllerPathSupport)
+ (instancetype)indexPathWithIndex:(NSUInteger)index;
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
- (NSIndexPath *)indexPathByRemovingLastIndex;
- (NSComparisonResult)compare:(NSIndexPath *)other;
@end

@interface NSTreeControllerTreeNode : NSTreeNode
- (instancetype)initWithRepresentedObject:(id)object treeController:(NSTreeController *)controller;
@end

static NSTreeNode *NSTreeNodeAtPath(NSTreeNode *root, NSIndexPath *path)
{
    NSTreeNode *node = root;
    if (path == nil)
        return node;
    for (NSUInteger i = 0; i < path.length; i++) {
        NSUInteger index = [path indexAtPosition:i];
        if (index >= node.childNodes.count)
            return nil;
        node = [node subnodeAtIndex:index];
    }
    return node;
}

@implementation NSTreeController

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _selectionIndexPaths = [[NSArray alloc] init];
        _selectedObjects = [[NSArray alloc] init];
        _rootNode = [[NSTreeControllerTreeNode alloc]
            initWithRepresentedObject:nil treeController:self];
        _arrangedObjects = _rootNode;
        _treeControllerFlags._preservesSelection = 1;
        _treeControllerFlags._selectsInsertedObjects = 1;
    }
    return self;
}

- (id)content { return [super content]; }
- (void)setContent:(id)value
{
    [super setContent:value];
    NSTreeNode *root = [[NSTreeControllerTreeNode alloc]
        initWithRepresentedObject:value treeController:self];
    _rootNode = root;
    _arrangedObjects = root;
    if (_childrenKeyPath != nil) {
        // Model-backed children are materialized by the node when accessed.
    } else if ([value respondsToSelector:@selector(objectEnumerator)]) {
        for (id object in value)
            [root insertObject:[self createChildNodeForRepresentedObject:object]
                inSubNodesAtIndex:root.childNodes.count];
    } else if (value != nil) {
        [root insertObject:[self createChildNodeForRepresentedObject:value]
            inSubNodesAtIndex:0];
    }
    [self setSelectionIndexPaths:@[]];
    // TODO: Add paged/lazy model-backed child materialization with KVO support.
}
- (NSTreeNode *)arrangedObjects { return _arrangedObjects; }
- (NSString *)childrenKeyPath { return _childrenKeyPath; }
- (void)setChildrenKeyPath:(NSString *)path
{
    _childrenKeyPath = [path copy];
    [self setContent:[super content]];
}
- (NSString *)countKeyPath { return _countKeyPath; }
- (void)setCountKeyPath:(NSString *)path { _countKeyPath = [path copy]; }
- (NSString *)leafKeyPath { return _leafKeyPath; }
- (void)setLeafKeyPath:(NSString *)path { _leafKeyPath = [path copy]; [self rearrangeObjects]; }
- (NSArray *)sortDescriptors { return _sortDescriptors; }
- (void)setSortDescriptors:(NSArray *)descriptors
{
    _sortDescriptors = [descriptors copy];
    [self rearrangeObjects];
}
- (NSArray *)selectionIndexPaths { return _selectionIndexPaths; }
- (NSIndexPath *)selectionIndexPath { NSArray *paths = (NSArray *)_selectionIndexPaths; return paths.count == 1 ? paths[0] : nil; }
- (NSArray *)selectedObjects { return _selectedObjects; }
- (NSArray *)selectedNodes
{
    NSMutableArray *nodes = [NSMutableArray array];
    for (NSIndexPath *path in _selectionIndexPaths) {
        NSTreeNode *node = NSTreeNodeAtPath(_rootNode, path);
        if (node != nil)
            [nodes addObject:node];
    }
    return nodes;
}
- (signed char)avoidsEmptySelection { return _treeControllerFlags._avoidsEmptySelection; }
- (void)setAvoidsEmptySelection:(signed char)value { _treeControllerFlags._avoidsEmptySelection = value != 0; }
- (signed char)preservesSelection { return _treeControllerFlags._preservesSelection; }
- (void)setPreservesSelection:(signed char)value { _treeControllerFlags._preservesSelection = value != 0; }
- (signed char)selectsInsertedObjects { return _treeControllerFlags._selectsInsertedObjects; }
- (void)setSelectsInsertedObjects:(signed char)value { _treeControllerFlags._selectsInsertedObjects = value != 0; }
- (signed char)alwaysUsesMultipleValuesMarker { return _treeControllerFlags._alwaysUsesMultipleValuesMarker; }
- (void)setAlwaysUsesMultipleValuesMarker:(signed char)value { _treeControllerFlags._alwaysUsesMultipleValuesMarker = value != 0; }
- (signed char)canInsert { return [self isEditable] ? 1 : 0; }
- (signed char)canInsertChild { return self.canInsert; }
- (signed char)canAddChild { return self.canInsert; }
- (id)newObject { return [super newObject]; }
- (id)newChildObject { return [self newObject]; }
- (id)createChildNodeForRepresentedObject:(id)object
{
    return [[NSTreeControllerTreeNode alloc] initWithRepresentedObject:object
        treeController:self];
}
- (NSString *)childrenKeyPathForNode:(NSTreeNode *)node { (void)node; return _childrenKeyPath; }
- (NSString *)countKeyPathForNode:(NSTreeNode *)node { (void)node; return _countKeyPath; }
- (NSString *)leafKeyPathForNode:(NSTreeNode *)node { (void)node; return _leafKeyPath; }

- (void)insertObject:(id)object atArrangedObjectIndexPath:(NSIndexPath *)path
{
    if (!self.canInsert || object == nil || path == nil || path.length == 0)
        return;
    NSIndexPath *parentPath = [path indexPathByRemovingLastIndex];
    NSTreeNode *parent = NSTreeNodeAtPath(_rootNode, parentPath);
    if (parent == nil)
        return;
    [parent insertObject:[self createChildNodeForRepresentedObject:object]
        inSubNodesAtIndex:[path indexAtPosition:path.length - 1]];
    if (self.selectsInsertedObjects)
        [self setSelectionIndexPaths:@[path]];
}
- (void)insertObjects:(NSArray *)objects atArrangedObjectIndexPaths:(NSArray *)paths
{
    NSUInteger count = MIN(objects.count, paths.count);
    for (NSUInteger i = 0; i < count; i++)
        [self insertObject:objects[i] atArrangedObjectIndexPath:paths[i]];
}
- (void)addObject:(id)object
{
    [self insertObject:object atArrangedObjectIndexPath:
        [NSIndexPath indexPathWithIndex:[(NSTreeNode *)_rootNode childNodes].count]];
}
- (void)addChildObject:(id)object { [self insertChild:object]; }
- (void)addChild:(id)child { [self addChildObject:child]; }
- (void)insertChild:(id)child
{
    if (!self.canInsertChild || child == nil)
        return;
    NSIndexPath *selection = self.selectionIndexPath;
    NSTreeNode *parent = selection == nil ? _rootNode : NSTreeNodeAtPath(_rootNode, selection);
    [parent insertObject:[self createChildNodeForRepresentedObject:child]
        inSubNodesAtIndex:parent.childNodes.count];
}
- (void)insert:(id)sender { (void)sender; [self insertChild:[self newChildObject]]; }
- (void)removeObjectAtArrangedObjectIndexPath:(NSIndexPath *)path
{
    if (!self.isEditable || path == nil || path.length == 0)
        return;
    NSTreeNode *parent = NSTreeNodeAtPath(_rootNode,
        [path indexPathByRemovingLastIndex]);
    NSUInteger index = [path indexAtPosition:path.length - 1];
    if (parent != nil && index < parent.childNodes.count)
        [parent removeObjectFromSubNodesAtIndex:index];
}
- (void)removeObjectsAtArrangedObjectIndexPaths:(NSArray *)paths
{
    for (NSIndexPath *path in [paths sortedArrayUsingSelector:@selector(compare:)].reverseObjectEnumerator)
        [self removeObjectAtArrangedObjectIndexPath:path];
}
- (void)removeObject:(id)object
{
    for (NSTreeNode *node in self.selectedNodes)
        if (node.representedObject == object) {
            [self removeObjectAtArrangedObjectIndexPath:node.indexPath];
            return;
        }
}
- (void)remove:(id)sender { (void)sender; for (NSTreeNode *node in self.selectedNodes) [self removeObjectAtArrangedObjectIndexPath:node.indexPath]; }
- (void)moveNode:(NSTreeNode *)node toIndexPath:(NSIndexPath *)path
{
    id object = node.representedObject;
    [self removeObjectAtArrangedObjectIndexPath:node.indexPath];
    [self insertObject:object atArrangedObjectIndexPath:path];
}
- (void)moveNodes:(NSArray *)nodes toIndexPath:(NSIndexPath *)path
{
    for (NSTreeNode *node in nodes) [self moveNode:node toIndexPath:path];
}
- (void)moveNodes:(NSArray *)nodes toIndexPaths:(NSArray *)paths
{
    NSUInteger count = MIN(nodes.count, paths.count);
    for (NSUInteger i = 0; i < count; i++) [self moveNode:nodes[i] toIndexPath:paths[i]];
}
- (signed char)setSelectionIndexPath:(NSIndexPath *)path
{
    return [self setSelectionIndexPaths:path == nil ? @[] : @[path]];
}
- (signed char)setSelectionIndexPaths:(NSArray *)paths
{
    NSMutableArray *validPaths = [NSMutableArray array];
    for (NSIndexPath *path in paths) {
        NSTreeNode *node = NSTreeNodeAtPath(_rootNode, path);
        if (node != nil)
            [validPaths addObject:path];
    }
    if (validPaths.count == 0 && self.avoidsEmptySelection &&
        [(NSTreeNode *)_rootNode countOfSubNodes] != 0)
        [validPaths addObject:[NSIndexPath indexPathWithIndex:0]];
    NSMutableArray *objects = [NSMutableArray arrayWithCapacity:validPaths.count];
    for (NSIndexPath *path in validPaths) {
        NSTreeNode *node = NSTreeNodeAtPath(_rootNode, path);
        if (node != nil)
            [objects addObject:node.representedObject ?: [NSNull null]];
    }
    _selectionIndexPaths = [validPaths copy];
    _selectedObjects = [objects copy];
    return 1;
}
- (void)rearrangeObjects
{
    NSArray *selectedNodes = self.preservesSelection ? self.selectedNodes : @[];
    if (_sortDescriptors != nil)
        [_rootNode sortWithSortDescriptors:_sortDescriptors recursively:YES];
    if (self.preservesSelection) {
        NSMutableArray *paths = [NSMutableArray arrayWithCapacity:selectedNodes.count];
        for (NSTreeNode *node in selectedNodes) {
            NSIndexPath *path = node.indexPath;
            if (path != nil)
                [paths addObject:path];
        }
        [self setSelectionIndexPaths:paths];
    }
}
- (void)dealloc
{
    (void)_modelObservingKeyPaths;
    (void)_treeStructureObservers;
}

@end
