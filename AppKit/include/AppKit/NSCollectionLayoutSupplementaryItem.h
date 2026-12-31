// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSCollectionLayoutItem.h>
#import <AppKit/NSCollectionLayoutAnchor.h>
@interface _NSCollectionLayoutSupplementaryItem : _NSCollectionLayoutItem {
@protected NSString *_elementKind; long long _zIndex; _NSCollectionLayoutAnchor *_containerAnchor; _NSCollectionLayoutAnchor *_itemAnchor; signed char _canAdjustContentSize;
}
@property (nonatomic) long long zIndex;
@property (readonly, nonatomic) NSString *elementKind;
@property (readonly, nonatomic) _NSCollectionLayoutAnchor *containerAnchor;
@property (readonly, nonatomic) _NSCollectionLayoutAnchor *itemAnchor;
@property (nonatomic) signed char canAdjustContentSize;
+ (instancetype)supplementaryItemWithSize:(id)size elementKind:(id)kind containerAnchor:(id)anchor;
+ (instancetype)supplementaryItemWithSize:(id)size elementKind:(id)kind containerAnchor:(id)container itemAnchor:(id)item;
- (instancetype)initWithSize:(id)size elementKind:(id)kind zIndex:(NSInteger)z contentInsets:(NSDirectionalEdgeInsets)insets containerAnchor:(id)container itemAnchor:(id)item edgeSpacing:(id)spacing name:(id)name canAdjustContentSize:(signed char)adjust;
@end
