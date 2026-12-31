// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarItemTreeNode.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSMutableArray.h>
@implementation NSTouchBarItemTreeNode
- (instancetype)init { return [self initWithNode:nil children:@[]]; }
- (instancetype)initWithNode:(NSTouchBarItemTreeNode *)node children:(NSArray *)children {
    if ((self = [super init])) _childNodes = [(children ?: node.childNodes ?: @[]) copy];
    return self;
}
- (NSArray *)childNodes { return _childNodes ?: @[]; }
- (void)setChildNodes:(NSArray *)nodes { _childNodes = [nodes copy] ?: @[]; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return [[[self class] alloc] initWithNode:self children:self.childNodes]; }
- (NSArray *)leafNodes {
    if (self.childNodes.count == 0) return @[self];
    NSMutableArray *leaves = [NSMutableArray array];
    for (NSTouchBarItemTreeNode *node in self.childNodes) [leaves addObjectsFromArray:node.leafNodes];
    return [leaves copy];
}
- (void)enumerateWithOrder:(NSInteger)order handler:(void (^)(NSTouchBarItemTreeNode *, BOOL *))handler {
    if (handler == nil) return;
    BOOL stop = NO;
    if (order <= 0) handler(self, &stop);
    if (!stop) for (NSTouchBarItemTreeNode *child in self.childNodes) { [child enumerateWithOrder:order handler:handler]; if (stop) break; }
    if (order > 0 && !stop) handler(self, &stop);
}
- (NSArray *)flatFilterWithOrder:(NSInteger)order handler:(BOOL (^)(NSTouchBarItemTreeNode *))handler {
    NSMutableArray *result = [NSMutableArray array];
    [self enumerateWithOrder:order handler:^(NSTouchBarItemTreeNode *node, BOOL *stop) { (void)stop; if (handler == nil || handler(node)) [result addObject:node]; }];
    return result;
}
- (NSTouchBarItemTreeNode *)nodeByReplacingChild:(NSTouchBarItemTreeNode *)child withNodes:(NSArray *)nodes {
    NSMutableArray *copy = [self.childNodes mutableCopy]; NSUInteger index = [copy indexOfObjectIdenticalTo:child];
    if (index == NSNotFound) return self;
    [copy removeObjectAtIndex:index]; if (nodes.count) [copy insertObjects:nodes atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(index, nodes.count)]];
    return [[[self class] alloc] initWithNode:self children:copy];
}
- (NSTouchBarItemTreeNode *)nodeByInsertingChild:(NSTouchBarItemTreeNode *)child atIndex:(NSInteger)index {
    if (child == nil) return self;
    NSMutableArray *copy = [self.childNodes mutableCopy]; NSUInteger slot = index < 0 ? 0 : (NSUInteger)index;
    if (slot > copy.count) slot = copy.count; [copy insertObject:child atIndex:slot];
    return [[[self class] alloc] initWithNode:self children:copy];
}
- (NSTouchBarItemTreeNode *)nodeByRemovingChild:(NSTouchBarItemTreeNode *)child { return [self nodeByReplacingChild:child withNodes:@[]]; }
- (NSTouchBarItemTreeNode *)nodeByMovingChild:(NSTouchBarItemTreeNode *)child toIndex:(NSInteger)index {
    NSMutableArray *copy = [self.childNodes mutableCopy]; NSUInteger old = [copy indexOfObjectIdenticalTo:child];
    if (old == NSNotFound) return self; [copy removeObjectAtIndex:old];
    NSUInteger slot = index < 0 ? 0 : (NSUInteger)index; if (slot > copy.count) slot = copy.count;
    [copy insertObject:child atIndex:slot]; return [[[self class] alloc] initWithNode:self children:copy];
}
@end
