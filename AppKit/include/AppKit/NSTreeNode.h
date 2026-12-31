// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSRange.h>

@class NSArray, NSIndexPath, NSMutableArray;

@interface NSTreeNode : NSObject <NSCopying> {
@protected
    id _childNodesProxy;
    void *_observationInfo;
    struct {
        unsigned int ignoreObserving:1;
        unsigned int reserved:31;
    } _NSTreeNodeFlags;
    id _representedObject;
    NSMutableArray *_childNodes;
    NSTreeNode *_parentNode;
}
+ (instancetype)treeNodeWithRepresentedObject:(id)object;
- (instancetype)initWithRepresentedObject:(id)object;
@property (readonly) id representedObject;
@property (readonly) NSIndexPath *indexPath;
@property (readonly, getter=isLeaf) signed char leaf;
@property (readonly, copy) NSArray *childNodes;
@property (readonly) NSMutableArray *mutableChildNodes;
@property (readonly, weak) NSTreeNode *parentNode;
- (NSUInteger)count;
- (NSUInteger)countOfSubNodes;
- (id)subnodeAtIndex:(NSUInteger)index;
- (id)objectInSubNodesAtIndex:(NSUInteger)index;
- (id)descendantNodeAtIndexPath:(NSIndexPath *)path;
- (id)objectAtIndexPath:(NSIndexPath *)path;
- (NSArray *)subNodesAtIndexes:(id)indexes;
- (void)getSubNodes:(id *)nodes range:(struct _NSRange)range;
- (void)insertObject:(id)object inSubNodesAtIndex:(NSUInteger)index;
- (void)removeObjectFromSubNodesAtIndex:(NSUInteger)index;
- (void)removeSubNodesAtIndexes:(id)indexes;
- (NSUInteger)childCountForKeyPath:(id)path;
- (void)sortWithSortDescriptors:(NSArray *)descriptors recursively:(signed char)recursively;
- (id)copyWithZone:(NSZone *)zone;
- (signed char)hasAncestor:(NSTreeNode *)ancestor;
- (void *)observationInfo;
- (void)setObservationInfo:(void *)info;
@end
