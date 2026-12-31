// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSCollectionLayoutItem.h>
#import <AppKit/NSCollectionLayoutSpacing.h>
@interface _NSCollectionLayoutGroup : _NSCollectionLayoutItem {
@private int _layoutAxis; signed char _isCustomGroup; NSArray *_subitems; long long _count; NSArray *_groupSupplementaryItems; _NSCollectionLayoutSpacing *_interItemSpacing; long long _groupOptions; id _subitemsProvider; id _frameProvider; id _customGroupItemProvider; id _visualFormatProvider; NSArray *_visualFormats;
}
@property (copy, nonatomic) NSArray *supplementaryItems;
@property (copy, nonatomic) _NSCollectionLayoutSpacing *interItemSpacing;
@property (readonly, nonatomic) signed char isHorizontalGroup;
@property (readonly, nonatomic) signed char isVerticalGroup;
@property (readonly, nonatomic) signed char isCustomGroup;
@property (nonatomic) long long groupOptions;
+ (instancetype)horizontalGroupWithSize:(id)size subitems:(NSArray *)items;
+ (instancetype)verticalGroupWithSize:(id)size subitems:(NSArray *)items;
+ (instancetype)horizontalGroupWithSize:(id)size subitem:(id)item count:(NSInteger)count;
+ (instancetype)verticalGroupWithSize:(id)size subitem:(id)item count:(NSInteger)count;
+ (instancetype)groupWithLayoutAxis:(int)axis size:(id)size subitems:(id)items count:(NSInteger)count;
+ (instancetype)customGroupWithSize:(id)size frameProvider:(id)provider;
- (instancetype)initWithlayoutSize:(id)size contentInsets:(NSDirectionalEdgeInsets)insets layoutAxis:(int)axis isCustomGroup:(signed char)custom subitems:(id)items count:(NSInteger)count supplementaryItems:(id)supplementary interItemSpacing:(id)spacing groupOptions:(NSInteger)options subitemsProvider:(id)provider frameProvider:(id)frames customGroupItemProvider:(id)customProvider visualFormats:(id)formats visualFormatProvider:(id)visualProvider;
@end
