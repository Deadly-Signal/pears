// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSCollectionLayoutDimension.h>
@interface _NSCollectionLayoutSize : NSObject <NSCopying> {
@private
    _NSCollectionLayoutDimension *_width;
    _NSCollectionLayoutDimension *_height;
}
@property (readonly, nonatomic) _NSCollectionLayoutDimension *width;
@property (readonly, nonatomic) _NSCollectionLayoutDimension *height;
+ (instancetype)sizeWithWidth:(_NSCollectionLayoutDimension *)width height:(_NSCollectionLayoutDimension *)height;
- (instancetype)initWithWidth:(_NSCollectionLayoutDimension *)width height:(_NSCollectionLayoutDimension *)height;
@end
