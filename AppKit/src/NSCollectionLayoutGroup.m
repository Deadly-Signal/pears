// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutGroup.h>
@implementation _NSCollectionLayoutGroup
+ (instancetype)horizontalGroupWithSize:(id)s subitems:(id)i{return [self groupWithLayoutAxis:0 size:s subitems:i count:0];}
+ (instancetype)verticalGroupWithSize:(id)s subitems:(id)i{return [self groupWithLayoutAxis:1 size:s subitems:i count:0];}
+ (instancetype)horizontalGroupWithSize:(id)s subitem:(id)i count:(NSInteger)c{return [self groupWithLayoutAxis:0 size:s subitems:(i?@[i]:@[]) count:c];}
+ (instancetype)verticalGroupWithSize:(id)s subitem:(id)i count:(NSInteger)c{return [self groupWithLayoutAxis:1 size:s subitems:(i?@[i]:@[]) count:c];}
+ (instancetype)groupWithLayoutAxis:(int)a size:(id)s subitems:(id)i count:(NSInteger)c{return [[self alloc]initWithlayoutSize:s contentInsets:(NSDirectionalEdgeInsets){0,0,0,0} layoutAxis:a isCustomGroup:0 subitems:i count:c supplementaryItems:nil interItemSpacing:nil groupOptions:0 subitemsProvider:nil frameProvider:nil customGroupItemProvider:nil visualFormats:nil visualFormatProvider:nil];}
+ (instancetype)customGroupWithSize:(id)s frameProvider:(id)p{return [[self alloc]initWithlayoutSize:s contentInsets:(NSDirectionalEdgeInsets){0,0,0,0} layoutAxis:0 isCustomGroup:1 subitems:nil count:0 supplementaryItems:nil interItemSpacing:nil groupOptions:0 subitemsProvider:nil frameProvider:p customGroupItemProvider:nil visualFormats:nil visualFormatProvider:nil];}
- (instancetype)initWithlayoutSize:(id)s contentInsets:(NSDirectionalEdgeInsets)i layoutAxis:(int)a isCustomGroup:(signed char)c subitems:(id)items count:(NSInteger)n supplementaryItems:(id)supplementary interItemSpacing:(id)spacing groupOptions:(NSInteger)o subitemsProvider:(id)p frameProvider:(id)f customGroupItemProvider:(id)cp visualFormats:(id)v visualFormatProvider:(id)vp{self=[super initWithSize:s supplementaryItems:nil decorationItems:nil contentInsets:i edgeSpacing:nil name:nil];if(self){_layoutAxis=a;_isCustomGroup=c;_subitems=[items copy];_count=n;_groupSupplementaryItems=[supplementary copy];_interItemSpacing=[spacing copy];_groupOptions=o;_subitemsProvider=[p copy];_frameProvider=[f copy];_customGroupItemProvider=[cp copy];_visualFormats=[v copy];_visualFormatProvider=[vp copy];}return self;}
- (id)supplementaryItems{return _groupSupplementaryItems;} - (void)setSupplementaryItems:(id)x{_groupSupplementaryItems=[x copy];}
- (id)interItemSpacing{return _interItemSpacing;} - (void)setInterItemSpacing:(id)x{_interItemSpacing=[x copy];}
- (signed char)isHorizontalGroup{return !_isCustomGroup&&_layoutAxis==0;} - (signed char)isVerticalGroup{return !_isCustomGroup&&_layoutAxis==1;} - (signed char)isCustomGroup{return _isCustomGroup;}
- (long long)groupOptions{return _groupOptions;} - (void)setGroupOptions:(long long)x{_groupOptions=x;}
- (id)copyWithZone:(NSZone *)z{(void)z;return [[self class]groupWithLayoutAxis:_layoutAxis size:_size subitems:_subitems count:_count];}
- (id)_apiRepresentation{return self;}
@end
