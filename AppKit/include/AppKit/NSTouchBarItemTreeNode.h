// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>
@class NSTouchBar, NSTouchBarItem;
@protocol NSTouchBarItemTreeParentNode <NSObject>
@property (readonly) NSTouchBar *touchBarContainingChildNodes;
@property (readonly) long long touchBarLayoutDirection;
@end
@interface NSTouchBarItemTreeNode : NSObject <NSCopying> {
@private NSArray *_childNodes;
}
@property (copy) NSArray *childNodes;
@property (readonly, copy) NSArray *leafNodes;
- (instancetype)initWithNode:(NSTouchBarItemTreeNode *)node children:(NSArray *)children;
- (NSTouchBarItemTreeNode *)nodeByReplacingChild:(NSTouchBarItemTreeNode *)child withNodes:(NSArray *)nodes;
- (NSTouchBarItemTreeNode *)nodeByInsertingChild:(NSTouchBarItemTreeNode *)child atIndex:(NSInteger)index;
- (NSTouchBarItemTreeNode *)nodeByRemovingChild:(NSTouchBarItemTreeNode *)child;
- (NSTouchBarItemTreeNode *)nodeByMovingChild:(NSTouchBarItemTreeNode *)child toIndex:(NSInteger)index;
- (void)enumerateWithOrder:(NSInteger)order handler:(void (^)(NSTouchBarItemTreeNode *node, BOOL *stop))handler;
- (NSArray *)flatFilterWithOrder:(NSInteger)order handler:(BOOL (^)(NSTouchBarItemTreeNode *node))handler;
@end
@interface NSTouchBarItemTreeItemNode : NSTouchBarItemTreeNode {
@private NSTouchBarItem *_item;
}
@property (readonly) NSTouchBarItem *item;
+ (instancetype)nodeForItem:(NSTouchBarItem *)item;
- (instancetype)initWithItem:(NSTouchBarItem *)item;
- (NSString *)itemIdentifier;
@end
@interface NSTouchBarItemTreeGroupItemNode : NSTouchBarItemTreeItemNode <NSTouchBarItemTreeParentNode>
- (NSTouchBar *)touchBarContainingChildNodes;
- (long long)touchBarLayoutDirection;
@end
@interface NSTouchBarItemTreeBarProviderNode : NSTouchBarItemTreeNode <NSTouchBarItemTreeParentNode> {
@private NSTouchBar *_touchBar;
}
@property (readonly) NSTouchBar *touchBar;
+ (instancetype)nodeForTouchBar:(NSTouchBar *)bar;
- (NSTouchBar *)touchBarContainingChildNodes;
- (long long)touchBarLayoutDirection;
- (NSString *)itemIdentifier;
@end
