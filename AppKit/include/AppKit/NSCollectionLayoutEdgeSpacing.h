// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSCollectionLayoutSpacing.h>
@interface _NSCollectionLayoutEdgeSpacing : NSObject <NSCopying> {
@private _NSCollectionLayoutSpacing *_leading,*_top,*_trailing,*_bottom;
}
@property (readonly, nonatomic) _NSCollectionLayoutSpacing *leading;
@property (readonly, nonatomic) _NSCollectionLayoutSpacing *top;
@property (readonly, nonatomic) _NSCollectionLayoutSpacing *trailing;
@property (readonly, nonatomic) _NSCollectionLayoutSpacing *bottom;
+ (instancetype)defaultSpacing;
+ (instancetype)fixedSpacing:(double)value;
+ (instancetype)flexibleSpacing:(double)value;
+ (instancetype)spacingForLeading:(id)leading top:(id)top trailing:(id)trailing bottom:(id)bottom;
- (instancetype)initWithLeading:(id)leading top:(id)top trailing:(id)trailing bottom:(id)bottom;
@end
