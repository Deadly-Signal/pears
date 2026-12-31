// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>

@class NSCollectionView;

@interface NSCollectionViewLayoutAttributes : NSObject <NSCopying> {
@private
    NSRect _frame;
    id _indexPath;
    id _representedElementKind;
    NSInteger _zIndex;
    BOOL _hidden;
}
@property (nonatomic) NSRect frame;
@property (nonatomic, copy) id indexPath;
@property (nonatomic, copy) id representedElementKind;
@property (nonatomic) NSInteger zIndex;
@property (nonatomic, getter=isHidden) BOOL hidden;
+ (instancetype)layoutAttributesForItemWithIndexPath:(id)indexPath;
+ (instancetype)layoutAttributesForSupplementaryViewOfKind:(id)kind
                                                withIndexPath:(id)indexPath;
@end

@interface NSCollectionViewLayoutInvalidationContext : NSObject
@property (nonatomic) BOOL invalidateEverything;
@property (nonatomic) BOOL invalidateDataSourceCounts;
@property (nonatomic, copy) NSArray *invalidatedItemIndexPaths;
@property (nonatomic, copy) NSArray *invalidatedSupplementaryIndexPaths;
- (void)invalidateItemsAtIndexPaths:(NSArray *)indexPaths;
@end

@interface NSCollectionViewLayout : NSObject {
@protected
    __weak NSCollectionView *_collectionView;
    BOOL _prepared;
}
@property (nonatomic, readonly, weak) NSCollectionView *collectionView;
- (void)setCollectionView:(NSCollectionView *)collectionView;
- (void)prepareLayout;
- (void)invalidateLayout;
- (void)invalidateLayoutWithContext:(NSCollectionViewLayoutInvalidationContext *)context;
- (NSCollectionViewLayoutInvalidationContext *)invalidationContextForBoundsChange:(NSRect)newBounds;
- (NSArray *)layoutAttributesForElementsInRect:(NSRect)rect;
- (NSCollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(id)indexPath;
- (NSCollectionViewLayoutAttributes *)layoutAttributesForSupplementaryViewOfKind:(id)kind
                                                                      atIndexPath:(id)indexPath;
- (NSSize)collectionViewContentSize;
- (NSPoint)targetContentOffsetForProposedContentOffset:(NSPoint)proposed
                                     withScrollingVelocity:(NSPoint)velocity;
@end
