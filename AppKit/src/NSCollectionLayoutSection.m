// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutSection.h>
@implementation _NSCollectionLayoutSection
+ (instancetype)layoutSectionWithLayoutGroup:(id)g{return [[self alloc]initWithLayoutGroup:g];}
- (instancetype)initWithLayoutGroup:(id)g{self=[super init];if(self){_layoutGroup=g;_boundarySupplementaryItems=@[];_decorationItems=@[];_supplementaryItems=@[];_pinnedSupplementaryItemIndexes=[NSIndexSet indexSet];}return self;}
- (NSDirectionalEdgeInsets)contentInsets{return _contentInsets;} - (void)setContentInsets:(NSDirectionalEdgeInsets)v{_contentInsets=v;}
- (double)interGroupSpacing{return _interGroupSpacing;} - (void)setInterGroupSpacing:(double)v{_interGroupSpacing=v;}
- (long long)orthogonalScrollingBehavior{return _orthogonalScrollingBehavior;} - (void)setOrthogonalScrollingBehavior:(long long)v{_orthogonalScrollingBehavior=v;}
- (id)boundarySupplementaryItems{return _boundarySupplementaryItems;} - (void)setBoundarySupplementaryItems:(id)v{_boundarySupplementaryItems=[v copy]?:@[];}
- (signed char)supplementariesFollowContentInsets{return _supplementariesFollowContentInsets;} - (void)setSupplementariesFollowContentInsets:(signed char)v{_supplementariesFollowContentInsets=v;}
- (id)visibleItemsTransformer{return _visibleItemsTransformer;} - (void)setVisibleItemsTransformer:(id)v{_visibleItemsTransformer=[v copy];}
- (id)decorationItems{return _decorationItems;} - (void)setDecorationItems:(id)v{_decorationItems=[v copy]?:@[];}
- (id)supplementaryItems{return _supplementaryItems;} - (void)setSupplementaryItems:(id)v{_supplementaryItems=[v copy]?:@[];}
- (id)pinnedSupplementaryItemIndexes{return _pinnedSupplementaryItemIndexes;} - (void)setPinnedSupplementaryItemIndexes:(id)v{_pinnedSupplementaryItemIndexes=[v copy]?:[NSIndexSet indexSet];}
- (id)copyWithZone:(NSZone *)z{(void)z;_NSCollectionLayoutSection *v=[[_NSCollectionLayoutSection alloc]initWithLayoutGroup:_layoutGroup];v->_contentInsets=_contentInsets;v->_interGroupSpacing=_interGroupSpacing;v->_orthogonalScrollingBehavior=_orthogonalScrollingBehavior;v.boundarySupplementaryItems=_boundarySupplementaryItems;v.supplementariesFollowContentInsets=_supplementariesFollowContentInsets;v.visibleItemsTransformer=_visibleItemsTransformer;v.decorationItems=_decorationItems;v.supplementaryItems=_supplementaryItems;v.pinnedSupplementaryItemIndexes=_pinnedSupplementaryItemIndexes;return v;}
- (id)_apiRepresentation{return self;}
@end
