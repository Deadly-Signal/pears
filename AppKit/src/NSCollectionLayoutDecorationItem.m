// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutDecorationItem.h>
#import <Foundation/NSString.h>
@implementation _NSCollectionLayoutDecorationItem
+ (instancetype)backgroundDecorationItemWithElementKind:(id)k{_NSCollectionLayoutDecorationItem *v=[[self alloc]initWithSize:nil supplementaryItems:nil decorationItems:nil contentInsets:(NSDirectionalEdgeInsets){0,0,0,0} edgeSpacing:nil name:nil];v->_elementKind=[k copy];v->_isBackgroundDecoration=1;return v;}
+ (instancetype)decorationItemWithSize:(id)s elementKind:(id)k containerAnchor:(id)a{_NSCollectionLayoutDecorationItem *v=[[self alloc]initWithSize:s supplementaryItems:nil decorationItems:nil contentInsets:(NSDirectionalEdgeInsets){0,0,0,0} edgeSpacing:nil name:nil];v->_elementKind=[k copy];v->_containerAnchor=a;return v;}
- (id)initWithSize:(id)s supplementaryItems:(id)a decorationItems:(id)b contentInsets:(NSDirectionalEdgeInsets)i edgeSpacing:(id)e name:(id)n{self=[super initWithSize:s supplementaryItems:a decorationItems:b contentInsets:i edgeSpacing:e name:n];return self;}
- (long long)zIndex{return _zIndex;} - (void)setZIndex:(long long)x{_zIndex=x;}
- (Class)_registrationViewClass{return _registrationViewClass;} - (void)_setRegistrationViewClass:(Class)x{_registrationViewClass=x;}
- (id)copyWithZone:(NSZone *)z{(void)z;_NSCollectionLayoutDecorationItem *v=[[_NSCollectionLayoutDecorationItem alloc]initWithSize:_size supplementaryItems:_supplementaryItems decorationItems:_decorationItems contentInsets:_contentInsets edgeSpacing:_edgeSpacing name:_name];v->_elementKind=[_elementKind copy];v->_containerAnchor=_containerAnchor;v->_zIndex=_zIndex;v->_registrationViewClass=_registrationViewClass;v->_isBackgroundDecoration=_isBackgroundDecoration;return v;}
- (id)_apiRepresentation{return self;}
@end
