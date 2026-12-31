// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSCollectionLayoutSize.h>
#import <AppKit/NSCollectionLayoutEdgeSpacing.h>
#import <Foundation/NSArray.h>
typedef struct NSDirectionalEdgeInsets { double top, leading, bottom, trailing; } NSDirectionalEdgeInsets;
@interface _NSCollectionLayoutItem : NSObject <NSCopying> {
@protected NSArray *_supplementaryItems; NSArray *_decorationItems; _NSCollectionLayoutEdgeSpacing *_edgeSpacing; NSString *_name; _NSCollectionLayoutSize *_size; NSDirectionalEdgeInsets _contentInsets;
}
@property (readonly, nonatomic) _NSCollectionLayoutSize *size;
@property (nonatomic) NSDirectionalEdgeInsets contentInsets;
@property (copy, nonatomic) _NSCollectionLayoutEdgeSpacing *edgeSpacing;
@property (copy, nonatomic) NSString *name;
+ (instancetype)itemWithSize:(id)size;
+ (instancetype)itemWithSize:(id)size supplementaryItems:(id)items;
+ (instancetype)itemWithSize:(id)size decorationItems:(id)items;
+ (instancetype)itemWithSize:(id)size supplementaryItems:(id)supplementary decorationItems:(id)decoration;
- (instancetype)initWithSize:(id)size supplementaryItems:(id)supplementary decorationItems:(id)decoration contentInsets:(NSDirectionalEdgeInsets)insets edgeSpacing:(id)spacing name:(id)name;
@end
