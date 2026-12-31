// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutItem.h>
@implementation _NSCollectionLayoutItem
+ (instancetype)itemWithSize:(id)s{return [self itemWithSize:s supplementaryItems:nil decorationItems:nil];}
+ (instancetype)itemWithSize:(id)s supplementaryItems:(id)i{return [self itemWithSize:s supplementaryItems:i decorationItems:nil];}
+ (instancetype)itemWithSize:(id)s decorationItems:(id)i{return [self itemWithSize:s supplementaryItems:nil decorationItems:i];}
+ (instancetype)itemWithSize:(id)s supplementaryItems:(id)a decorationItems:(id)b{return [[self alloc]initWithSize:s supplementaryItems:a decorationItems:b contentInsets:(NSDirectionalEdgeInsets){0,0,0,0} edgeSpacing:nil name:nil];}
- (instancetype)initWithSize:(id)s supplementaryItems:(id)a decorationItems:(id)b contentInsets:(NSDirectionalEdgeInsets)i edgeSpacing:(id)e name:(id)n{self=[super init];if(self){_size=s;_supplementaryItems=[a copy];_decorationItems=[b copy];_contentInsets=i;_edgeSpacing=[e copy];_name=[n copy];}return self;}
- (id)size{return _size;} - (NSDirectionalEdgeInsets)contentInsets{return _contentInsets;} - (void)setContentInsets:(NSDirectionalEdgeInsets)i{_contentInsets=i;}
- (id)edgeSpacing{return _edgeSpacing;} - (void)setEdgeSpacing:(id)e{_edgeSpacing=[e copy];}
- (id)name{return _name;} - (void)setName:(id)n{_name=[n copy];}
- (id)copyWithZone:(NSZone *)zone{(void)zone;return [[[self class]alloc]initWithSize:_size supplementaryItems:_supplementaryItems decorationItems:_decorationItems contentInsets:_contentInsets edgeSpacing:_edgeSpacing name:_name];}
- (id)_apiRepresentation{return self;}
@end
