// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCollectionViewLayout.h>

typedef NSInteger NSCollectionViewScrollDirection;
enum {
    NSCollectionViewScrollDirectionVertical = 0,
    NSCollectionViewScrollDirectionHorizontal = 1
};

@interface NSCollectionViewFlowLayoutInvalidationContext : NSCollectionViewLayoutInvalidationContext
{
@private
    struct {
        unsigned int invalidateDelegateMetrics:1;
        unsigned int invalidateAttributes:1;
    } _flowLayoutInvalidationFlags;
}
@property (nonatomic) BOOL invalidateFlowLayoutDelegateMetrics;
@property (nonatomic) BOOL invalidateFlowLayoutAttributes;
@property (nonatomic) NSSize contentSizeAdjustment;
@property (nonatomic) NSPoint scrollOriginAdjustment;
@end

@interface NSCollectionViewFlowLayout : NSCollectionViewLayout {
@protected
    NSSize _itemSize;
    NSSize _headerReferenceSize;
    NSSize _footerReferenceSize;
    NSSize _estimatedItemSize;
    NSSize _sectionInset;
    double _minimumLineSpacing;
    double _minimumInteritemSpacing;
    NSCollectionViewScrollDirection _scrollDirection;
    BOOL _sectionHeadersPinToVisibleBounds;
    BOOL _sectionFootersPinToVisibleBounds;
}
@property (nonatomic) NSSize itemSize;
@property (nonatomic) NSSize headerReferenceSize;
@property (nonatomic) NSSize footerReferenceSize;
@property (nonatomic) NSSize estimatedItemSize;
@property (nonatomic) NSSize sectionInset;
@property (nonatomic) double minimumLineSpacing;
@property (nonatomic) double minimumInteritemSpacing;
@property (nonatomic) NSCollectionViewScrollDirection scrollDirection;
@property (nonatomic) BOOL sectionHeadersPinToVisibleBounds;
@property (nonatomic) BOOL sectionFootersPinToVisibleBounds;
@end
