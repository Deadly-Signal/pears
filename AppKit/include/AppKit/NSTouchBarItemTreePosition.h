// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <AppKit/NSTouchBarItemTreeNode.h>
@interface NSTouchBarItemTreePosition : NSObject <NSCopying> {
@private NSTouchBarItemTreeNode<NSTouchBarItemTreeParentNode> *_parentNode;
    long long _indexInParent;
}
@property (readonly, copy) NSTouchBarItemTreeNode<NSTouchBarItemTreeParentNode> *parentNode;
@property (readonly) long long indexInParent;
+ (instancetype)positionInParentNode:(NSTouchBarItemTreeNode<NSTouchBarItemTreeParentNode> *)node atIndex:(long long)index;
@end
