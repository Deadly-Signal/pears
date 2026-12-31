// SPDX-License-Identifier: MIT
#import <AppKit/NSTreeNode.h>
#import <Foundation/NSFoundationExtras.h>
#import <Foundation/NSKeyValueCoding.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSString.h>

@interface NSIndexPath (NSTreeNodePathSupport)
+ (instancetype)indexPathWithIndex:(NSUInteger)index;
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
- (NSIndexPath *)indexPathByAddingIndex:(NSUInteger)index;
@end

@implementation NSTreeNode

+ (instancetype)treeNodeWithRepresentedObject:(id)object
{
    return [[self alloc] initWithRepresentedObject:object];
}

- (instancetype)init
{
    return [self initWithRepresentedObject:nil];
}

- (instancetype)initWithRepresentedObject:(id)object
{
    self = [super init];
    if (self != nil) {
        _representedObject = object;
        _childNodes = [[NSMutableArray alloc] init];
    }
    return self;
}

- (id)representedObject { return _representedObject; }
- (NSIndexPath *)indexPath
{
    if (_parentNode == nil)
        return nil;
    NSUInteger index = [_parentNode->_childNodes indexOfObjectIdenticalTo:self];
    NSIndexPath *parentPath = _parentNode.indexPath;
    return parentPath == nil ? [NSIndexPath indexPathWithIndex:index] :
        [parentPath indexPathByAddingIndex:index];
}
- (signed char)isLeaf { return _childNodes.count == 0; }
- (NSArray *)childNodes { [self willAccessChildNodes]; return [_childNodes copy]; }
- (NSMutableArray *)mutableChildNodes { return _childNodes; }
- (NSTreeNode *)parentNode { return _parentNode; }
- (NSUInteger)count { return _childNodes.count; }
- (NSUInteger)countOfSubNodes { return _childNodes.count; }
- (id)subnodeAtIndex:(NSUInteger)index { [self willAccessChildNodes]; return _childNodes[index]; }
- (id)objectInSubNodesAtIndex:(NSUInteger)index { [self willAccessChildNodes]; return _childNodes[index]; }

- (id)descendantNodeAtIndexPath:(NSIndexPath *)path
{
    NSTreeNode *node = self;
    [self willAccessChildNodes];
    NSUInteger length = path.length;
    for (NSUInteger position = 0; position < length; position++) {
        NSUInteger index = [path indexAtPosition:position];
        if (index >= node->_childNodes.count)
            return nil;
        node = node->_childNodes[index];
    }
    return node;
}

- (id)objectAtIndexPath:(NSIndexPath *)path
{
    return [[self descendantNodeAtIndexPath:path] representedObject];
}

- (NSArray *)subNodesAtIndexes:(id)indexes
{
    [self willAccessChildNodes];
    return [_childNodes objectsAtIndexes:indexes];
}

- (void)getSubNodes:(id *)nodes range:(struct _NSRange)range
{
    [self willAccessChildNodes];
    for (NSUInteger i = 0; i < range.length; i++)
        nodes[i] = [_childNodes objectAtIndex:range.location + i];
}

- (void)insertObject:(id)object inSubNodesAtIndex:(NSUInteger)index
{
    NSTreeNode *node = [object isKindOfClass:[NSTreeNode class]]
        ? object : [[self class] treeNodeWithRepresentedObject:object];
    if (node == self || [self hasAncestor:node])
        return;
    [node _detachFromParent];
    [_childNodes insertObject:node atIndex:index];
    node->_parentNode = self;
}

- (void)removeObjectFromSubNodesAtIndex:(NSUInteger)index
{
    NSTreeNode *node = _childNodes[index];
    [_childNodes removeObjectAtIndex:index];
    node->_parentNode = nil;
}

- (void)removeSubNodesAtIndexes:(id)indexes
{
    NSArray *removed = [_childNodes objectsAtIndexes:indexes];
    [_childNodes removeObjectsAtIndexes:indexes];
    for (NSTreeNode *node in removed)
        node->_parentNode = nil;
}

- (NSUInteger)childCountForKeyPath:(id)path
{
    id value = [_representedObject valueForKeyPath:path];
    return [value respondsToSelector:@selector(count)] ? [value count] : 0;
}

- (void)sortWithSortDescriptors:(NSArray *)descriptors recursively:(signed char)recursively
{
    [_childNodes sortUsingDescriptors:descriptors];
    if (recursively)
        for (NSTreeNode *node in _childNodes)
            [node sortWithSortDescriptors:descriptors recursively:YES];
}

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSTreeNode *copy = [[[self class] alloc] initWithRepresentedObject:
        _representedObject];
    for (NSTreeNode *child in _childNodes)
        [copy insertObject:[child copy] inSubNodesAtIndex:copy.count];
    return copy;
}

- (signed char)hasAncestor:(NSTreeNode *)ancestor
{
    for (NSTreeNode *node = _parentNode; node != nil; node = node->_parentNode)
        if (node == ancestor)
            return 1;
    return 0;
}

- (void)_detachFromParent
{
    if (_parentNode == nil)
        return;
    NSUInteger index = [_parentNode->_childNodes indexOfObjectIdenticalTo:self];
    if (index != NSNotFound)
        [_parentNode->_childNodes removeObjectAtIndex:index];
    _parentNode = nil;
}

- (void *)observationInfo { return _observationInfo; }
- (void)setObservationInfo:(void *)info { _observationInfo = info; }
- (void)willAccessChildNodes { }
- (void)_disableObserving { _NSTreeNodeFlags.ignoreObserving = 1; }
- (void)_enableObserving { _NSTreeNodeFlags.ignoreObserving = 0; }
- (signed char)_ignoreObserving { return _NSTreeNodeFlags.ignoreObserving; }
- (id)_privateChildNodes { return _childNodes; }
- (id)_indexPath { return self.indexPath; }
- (id)observedObject { return _representedObject; }
- (void)startObservingModelKeyPath:(id)path { (void)path; }
- (void)observeValueForKeyPath:(id)path ofObject:(id)object change:(id)change context:(void *)context
{
    (void)path; (void)object; (void)change; (void)context;
}
- (void)dealloc
{
    for (NSTreeNode *node in _childNodes)
        node->_parentNode = nil;
}
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %@>", NSStringFromClass([self class]),
        _representedObject];
}

@end
