// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemTree.h>
#import <AppKit/NSTouchBarItemTreeNode.h>
#import <AppKit/NSTouchBarItemTreePosition.h>
#import <Foundation/NSMutableArray.h>
static NSTouchBarItemTreeNode *PBNodeWithChildren(NSTouchBarItemTreeNode *node, NSArray *children) {
    NSTouchBarItemTreeNode *copy = nil;
    if ([node isKindOfClass:[NSTouchBarItemTreeBarProviderNode class]]) {
        copy = [NSTouchBarItemTreeBarProviderNode nodeForTouchBar:[(NSTouchBarItemTreeBarProviderNode *)node touchBar]];
    } else if ([node isKindOfClass:[NSTouchBarItemTreeItemNode class]]) {
        copy = [[(NSTouchBarItemTreeItemNode *)node class] nodeForItem:[(NSTouchBarItemTreeItemNode *)node item]];
    } else {
        copy = [[[node class] alloc] init];
    }
    copy.childNodes = children ?: @[];
    return copy;
}

static NSTouchBarItemTreeNode *PBReplacingChildPath(NSTouchBarItemTreeNode *root,
                                                     NSTouchBarItemTreeNode *parent,
                                                     NSTouchBarItemTreeNode *replacement) {
    if (root == parent) return replacement;
    for (NSTouchBarItemTreeNode *child in root.childNodes) {
        NSTouchBarItemTreeNode *updated = PBReplacingChildPath(child, parent, replacement);
        if (updated != child) {
            NSMutableArray *children = [root.childNodes mutableCopy];
            NSUInteger index = [children indexOfObjectIdenticalTo:child];
            [children replaceObjectAtIndex:index withObject:updated];
            return PBNodeWithChildren(root, children);
        }
    }
    return root;
}

@implementation NSTouchBarItemTree
+ (instancetype)itemTreeWithTouchBars:(NSArray *)bars {
    NSMutableArray *children = [NSMutableArray array];
    for (NSTouchBar *bar in bars) {
        NSTouchBarItemTreeBarProviderNode *provider = [NSTouchBarItemTreeBarProviderNode nodeForTouchBar:bar];
        NSMutableArray *itemNodes = [NSMutableArray array];
        for (NSTouchBarItem *item in bar.items) [itemNodes addObject:[NSTouchBarItemTreeItemNode nodeForItem:item]];
        provider.childNodes = itemNodes;
        [children addObject:provider];
    }
    NSTouchBarItemTreeBarProviderNode *root = [[NSTouchBarItemTreeBarProviderNode alloc] init];
    root.childNodes = children;
    return [[self alloc] initWithRootNode:root centeredRootNode:nil];
}
+ (instancetype)itemTreeWithDefaultPresetTouchBars:(NSArray *)bars { return [self itemTreeWithTouchBars:bars]; }
- (instancetype)init { return [self initWithRootNode:[[NSTouchBarItemTreeBarProviderNode alloc] init] centeredRootNode:nil]; }
- (instancetype)initWithRootNode:(NSTouchBarItemTreeBarProviderNode *)root centeredRootNode:(NSTouchBarItemTreeNode *)center {
    if ((self = [super init])) { _rootNode = root; _centeredRootNode = center; }
    return self;
}
- (NSTouchBarItemTreeBarProviderNode *)rootNode { return _rootNode; }
- (NSTouchBarItemTreeNode *)centeredRootNode { return _centeredRootNode; }
- (NSArray *)leafNodes { return _rootNode.leafNodes; }
- (NSArray *)layoutOrderedLeafNodes { return self.leafNodes; }
- (NSArray *)centeredLeafNodes { return _centeredRootNode.leafNodes ?: @[]; }
- (NSArray *)prioritizedLeafNodes {
    return [self.leafNodes sortedArrayUsingComparator:^NSComparisonResult(id a, id b) {
        id leftItem = [a respondsToSelector:@selector(item)] ? [a item] : nil;
        id rightItem = [b respondsToSelector:@selector(item)] ? [b item] : nil;
        float left = [leftItem visibilityPriority];
        float right = [rightItem visibilityPriority];
        return left < right ? NSOrderedAscending : (left > right ? NSOrderedDescending : NSOrderedSame);
    }];
}
- (id)copyWithZone:(NSZone *)zone { (void)zone; return [[NSTouchBarItemTree alloc] initWithRootNode:_rootNode centeredRootNode:_centeredRootNode]; }
- (NSTouchBarItemTreeNode *)nodeForBar:(NSTouchBar *)bar {
    __block NSTouchBarItemTreeNode *found = nil;
    [_rootNode enumerateWithOrder:0 handler:^(NSTouchBarItemTreeNode *node, BOOL *stop) { if ([node isKindOfClass:[NSTouchBarItemTreeBarProviderNode class]] && [(NSTouchBarItemTreeBarProviderNode *)node touchBar] == bar) { found = node; *stop = YES; } }];
    return found;
}
- (NSTouchBarItemTreeNode *)nodeForItem:(NSTouchBarItem *)item {
    __block NSTouchBarItemTreeNode *found = nil;
    [_rootNode enumerateWithOrder:0 handler:^(NSTouchBarItemTreeNode *node, BOOL *stop) { if ([node isKindOfClass:[NSTouchBarItemTreeItemNode class]] && [(NSTouchBarItemTreeItemNode *)node item] == item) { found = node; *stop = YES; } }];
    return found;
}
- (NSTouchBarItemTreeNode *)parentNodeForNode:(NSTouchBarItemTreeNode *)node { return [self parentNodeForNode:node outIndex:NULL]; }
- (NSTouchBarItemTreeNode *)parentNodeForNode:(NSTouchBarItemTreeNode *)node outIndex:(NSInteger *)index {
    __block NSTouchBarItemTreeNode *parent = nil;
    [_rootNode enumerateWithOrder:0 handler:^(NSTouchBarItemTreeNode *candidate, BOOL *stop) {
        NSUInteger childIndex = [candidate.childNodes indexOfObjectIdenticalTo:node];
        if (childIndex != NSNotFound) { parent = candidate; if (index) *index = (NSInteger)childIndex; *stop = YES; }
    }];
    return parent;
}
- (NSTouchBarItemTreePosition *)positionOfNode:(NSTouchBarItemTreeNode *)node {
    NSInteger index = -1; NSTouchBarItemTreeNode *parent = [self parentNodeForNode:node outIndex:&index];
    return parent ? [NSTouchBarItemTreePosition positionInParentNode:(id)parent atIndex:index] : nil;
}
- (NSTouchBarItemTree *)treeByInsertingItem:(NSTouchBarItem *)item toBeAfterNode:(NSTouchBarItemTreeNode *)node {
    NSTouchBarItemTreeNode *parent = node ? [self parentNodeForNode:node] : _rootNode;
    if (parent == nil) return self;
    NSInteger index = -1; if (node) (void)[self parentNodeForNode:node outIndex:&index];
    NSMutableArray *children = [parent.childNodes mutableCopy];
    NSUInteger slot = index < 0 ? 0 : MIN((NSUInteger)index + 1, children.count);
    [children insertObject:[NSTouchBarItemTreeItemNode nodeForItem:item] atIndex:slot];
    NSTouchBarItemTreeNode *inserted = PBNodeWithChildren(parent, children);
    NSTouchBarItemTreeNode *root = PBReplacingChildPath(_rootNode, parent, inserted);
    return [[[self class] alloc] initWithRootNode:(id)root centeredRootNode:_centeredRootNode];
}
- (NSTouchBarItemTree *)treeByRemovingNode:(NSTouchBarItemTreeNode *)node {
    NSTouchBarItemTreeNode *parent = [self parentNodeForNode:node];
    if (parent == nil) return self;
    NSMutableArray *children = [parent.childNodes mutableCopy];
    NSUInteger index = [children indexOfObjectIdenticalTo:node];
    if (index == NSNotFound) return self;
    [children removeObjectAtIndex:index];
    NSTouchBarItemTreeNode *updated = PBNodeWithChildren(parent, children);
    NSTouchBarItemTreeNode *root = PBReplacingChildPath(_rootNode, parent, updated);
    return [[[self class] alloc] initWithRootNode:(id)root centeredRootNode:_centeredRootNode];
}
- (NSTouchBarItemTree *)treeByRemovingItemIdentifier:(NSString *)identifier {
    for (NSTouchBarItemTreeNode *node in self.leafNodes) {
        NSString *nodeIdentifier = [node respondsToSelector:@selector(itemIdentifier)] ? [(id)node itemIdentifier] : nil;
        if ([nodeIdentifier isEqual:identifier]) return [self treeByRemovingNode:node];
    }
    return self;
}
- (NSTouchBarItemTree *)treeByReplacingNode:(NSTouchBarItemTreeNode *)node withNode:(NSTouchBarItemTreeNode *)replacement {
    NSTouchBarItemTreeNode *parent = [self parentNodeForNode:node];
    if (parent == nil) return self;
    NSMutableArray *children = [parent.childNodes mutableCopy];
    NSUInteger index = [children indexOfObjectIdenticalTo:node];
    if (index == NSNotFound) return self;
    [children replaceObjectAtIndex:index withObject:replacement];
    NSTouchBarItemTreeNode *updated = PBNodeWithChildren(parent, children);
    NSTouchBarItemTreeNode *root = PBReplacingChildPath(_rootNode, parent, updated);
    return [[[self class] alloc] initWithRootNode:(id)root centeredRootNode:_centeredRootNode];
}
- (NSString *)debugDescription { return [NSString stringWithFormat:@"<%@: leaves=%@>", NSStringFromClass([self class]), self.leafNodes]; }
@end
