// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSCollectionLayoutGroup.h>
#import <Foundation/NSIndexSet.h>
@interface _NSCollectionLayoutSection : NSObject <NSCopying> {
@private _NSCollectionLayoutGroup *_layoutGroup; NSDirectionalEdgeInsets _contentInsets; double _interGroupSpacing; long long _orthogonalScrollingBehavior; NSArray *_boundarySupplementaryItems; signed char _supplementariesFollowContentInsets; id _visibleItemsTransformer; NSArray *_decorationItems; NSArray *_supplementaryItems; NSIndexSet *_pinnedSupplementaryItemIndexes;
}
@property (nonatomic) NSDirectionalEdgeInsets contentInsets;
@property (nonatomic) double interGroupSpacing;
@property (nonatomic) long long orthogonalScrollingBehavior;
@property (copy, nonatomic) NSArray *boundarySupplementaryItems;
@property (nonatomic) signed char supplementariesFollowContentInsets;
@property (copy, nonatomic) id visibleItemsTransformer;
@property (copy, nonatomic) NSArray *decorationItems;
@property (copy, nonatomic) NSArray *supplementaryItems;
@property (copy, nonatomic) NSIndexSet *pinnedSupplementaryItemIndexes;
+ (instancetype)layoutSectionWithLayoutGroup:(id)group;
- (instancetype)initWithLayoutGroup:(id)group;
@end
