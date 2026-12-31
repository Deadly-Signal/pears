// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutSupplementaryItem.h>
@implementation _NSCollectionLayoutSupplementaryItem
+ (instancetype)supplementaryItemWithSize:(id)s elementKind:(id)k containerAnchor:(id)a{return [self supplementaryItemWithSize:s elementKind:k containerAnchor:a itemAnchor:nil];}
+ (instancetype)supplementaryItemWithSize:(id)s elementKind:(id)k containerAnchor:(id)c itemAnchor:(id)i{return [[self alloc]initWithSize:s elementKind:k zIndex:0 contentInsets:(NSDirectionalEdgeInsets){0,0,0,0} containerAnchor:c itemAnchor:i edgeSpacing:nil name:nil canAdjustContentSize:0];}
- (instancetype)initWithSize:(id)s elementKind:(id)k zIndex:(NSInteger)z contentInsets:(NSDirectionalEdgeInsets)i containerAnchor:(id)c itemAnchor:(id)a edgeSpacing:(id)e name:(id)n canAdjustContentSize:(signed char)adjust{self=[super initWithSize:s supplementaryItems:nil decorationItems:nil contentInsets:i edgeSpacing:e name:n];if(self){_elementKind=[k copy];_zIndex=z;_containerAnchor=c;_itemAnchor=a;_canAdjustContentSize=adjust;}return self;}
- (id)elementKind{return _elementKind;} - (id)containerAnchor{return _containerAnchor;} - (id)itemAnchor{return _itemAnchor;}
- (long long)zIndex{return _zIndex;} - (void)setZIndex:(long long)x{_zIndex=x;} - (signed char)canAdjustContentSize{return _canAdjustContentSize;} - (void)setCanAdjustContentSize:(signed char)x{_canAdjustContentSize=x;}
- (id)copyWithZone:(NSZone *)z{(void)z;return [[[self class]alloc]initWithSize:_size elementKind:_elementKind zIndex:_zIndex contentInsets:_contentInsets containerAnchor:_containerAnchor itemAnchor:_itemAnchor edgeSpacing:_edgeSpacing name:_name canAdjustContentSize:_canAdjustContentSize];}
- (id)_apiRepresentation{return self;}
@end
