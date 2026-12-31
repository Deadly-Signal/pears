// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSArray.h>
@class NSTouchBarItemTreeNode, NSTouchBarItemTreeBarProviderNode, NSTouchBarItemTreePosition;
@interface NSTouchBarItemTree : NSObject <NSCopying> {
@private
    NSTouchBarItemTreeBarProviderNode *_rootNode;
    NSTouchBarItemTreeNode *_centeredRootNode;
}
@property (readonly, copy) NSArray *leafNodes;
@property (readonly, copy) NSArray *layoutOrderedLeafNodes;
@property (readonly, copy) NSArray *centeredLeafNodes;
@property (readonly, copy) NSArray *prioritizedLeafNodes;
@property (readonly, copy) NSTouchBarItemTreeBarProviderNode *rootNode;
@property (readonly, copy) NSTouchBarItemTreeNode *centeredRootNode;
+ (instancetype)itemTreeWithTouchBars:(NSArray *)bars;
+ (instancetype)itemTreeWithDefaultPresetTouchBars:(NSArray *)bars;
- (instancetype)initWithRootNode:(NSTouchBarItemTreeBarProviderNode *)root centeredRootNode:(NSTouchBarItemTreeNode *)center;
- (NSTouchBarItemTreeNode *)nodeForBar:(NSTouchBar *)bar;
- (NSTouchBarItemTreeNode *)nodeForItem:(NSTouchBarItem *)item;
- (NSTouchBarItemTreeNode *)parentNodeForNode:(NSTouchBarItemTreeNode *)node;
- (NSTouchBarItemTreeNode *)parentNodeForNode:(NSTouchBarItemTreeNode *)node outIndex:(NSInteger *)index;
- (NSTouchBarItemTree *)treeByInsertingItem:(NSTouchBarItem *)item toBeAfterNode:(NSTouchBarItemTreeNode *)node;
- (NSTouchBarItemTree *)treeByRemovingNode:(NSTouchBarItemTreeNode *)node;
- (NSTouchBarItemTree *)treeByRemovingItemIdentifier:(NSString *)identifier;
- (NSTouchBarItemTree *)treeByReplacingNode:(NSTouchBarItemTreeNode *)node withNode:(NSTouchBarItemTreeNode *)replacement;
- (NSTouchBarItemTreePosition *)positionOfNode:(NSTouchBarItemTreeNode *)node;
- (NSString *)debugDescription;
@end
