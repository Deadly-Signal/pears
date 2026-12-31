// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutBoundarySupplementaryItem.h>
@implementation _NSCollectionLayoutBoundarySupplementaryItem
+ (instancetype)boundarySupplementaryItemWithSize:(id)s elementKind:(id)k alignment:(NSInteger)a{return [self boundarySupplementaryItemWithSize:s elementKind:k alignment:a offset:NSZeroPoint];}
+ (instancetype)boundarySupplementaryItemWithSize:(id)s elementKind:(id)k alignment:(NSInteger)a offset:(NSPoint)o{_NSCollectionLayoutBoundarySupplementaryItem *item=[[_NSCollectionLayoutBoundarySupplementaryItem alloc]initWithSize:s elementKind:k zIndex:0 contentInsets:(NSDirectionalEdgeInsets){0,0,0,0} containerAnchor:nil itemAnchor:nil edgeSpacing:nil name:nil canAdjustContentSize:0];item->_alignment=a;item->_offset=o;return item;}
- (long long)alignment{return _alignment;} - (NSPoint)offset{return _offset;}
- (signed char)extendsBoundary{return _extendsBoundary;} - (void)setExtendsBoundary:(signed char)x{_extendsBoundary=x;}
- (signed char)pinToVisibleBounds{return _pinToVisibleBounds;} - (void)setPinToVisibleBounds:(signed char)x{_pinToVisibleBounds=x;}
- (id)copyWithZone:(NSZone *)z{(void)z;_NSCollectionLayoutBoundarySupplementaryItem *item=[[_NSCollectionLayoutBoundarySupplementaryItem alloc]initWithSize:_size elementKind:_elementKind zIndex:_zIndex contentInsets:_contentInsets containerAnchor:_containerAnchor itemAnchor:_itemAnchor edgeSpacing:_edgeSpacing name:_name canAdjustContentSize:_canAdjustContentSize];item->_alignment=_alignment;item->_offset=_offset;item->_extendsBoundary=_extendsBoundary;item->_pinToVisibleBounds=_pinToVisibleBounds;return item;}
@end
