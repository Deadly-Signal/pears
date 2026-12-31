// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCollectionViewLayout.h>
#import <AppKit/NSEdgeInsets.h>
#import <Foundation/NSArray.h>

@class NSCollectionLayoutSection;
@class NSCollectionViewCompositionalLayoutConfiguration;

typedef id (^NSCollectionViewCompositionalLayoutSectionProvider)(NSInteger sectionIndex, id environment);

@interface NSCollectionViewCompositionalLayoutConfiguration : NSObject <NSCopying> {
@private
    NSInteger _safeAreaReference;
    NSInteger _scrollDirection;
    double _interSectionSpacing;
    NSArray *_boundarySupplementaryItems;
}
@property (nonatomic) NSInteger scrollDirection;
@property (nonatomic) double interSectionSpacing;
@property (nonatomic, copy) NSArray *boundarySupplementaryItems;
+ (instancetype)defaultConfiguration;
- (instancetype)initWithScrollDirection:(NSInteger)direction
                    interSectionSpacing:(double)spacing
              boundarySupplememtaryItems:(NSArray *)items
                     safeAreaReference:(NSInteger)reference;
- (instancetype)initWithScrollDirection:(NSInteger)direction
                    interSectionSpacing:(double)spacing
              boundarySupplementaryItems:(NSArray *)items
                     safeAreaReference:(NSInteger)reference;
@end

@interface NSCollectionViewCompositionalLayout : NSCollectionViewLayout {
@private
    NSCollectionViewCompositionalLayoutConfiguration *_configuration;
    signed char _defersInitialSolveUntilPrepare;
    signed char _shouldAdjustContentInsetModeForCollectionViewNeverMode;
    signed char _isInUpdateVisibleCellsPass;
    signed char _layoutRTL;
    signed char _roundsToScreenScale;
    NSCollectionLayoutSection *_layoutSectionTemplate;
    NSCollectionViewCompositionalLayoutSectionProvider _layoutSectionProvider;
    id _solver;
    id _dataSourceSnapshotter;
    unsigned long long _edgesForSafeAreaPropagation;
    id _updateVisibleCellsContext;
    id _currentUpdate;
    id _currentResolveResult;
    NSCollectionViewLayoutAttributes *_currentDropIndicatorAttributes;
    NSSize _memoizedPreviousInvalidationCollectionViewBoundsSize;
    NSEdgeInsets _memoizedDynamicAnimatorWorldAdjustingInsets;
    NSEdgeInsets _memoizedPreviousLayoutMargins;
    NSRect _contentFrame;
}
@property (nonatomic, copy) NSCollectionViewCompositionalLayoutConfiguration *configuration;
- (instancetype)initWithSection:(NSCollectionLayoutSection *)section;
- (instancetype)initWithSection:(NSCollectionLayoutSection *)section
                  configuration:(NSCollectionViewCompositionalLayoutConfiguration *)configuration;
- (instancetype)initWithSectionProvider:(NSCollectionViewCompositionalLayoutSectionProvider)provider;
- (instancetype)initWithSectionProvider:(NSCollectionViewCompositionalLayoutSectionProvider)provider
                          configuration:(NSCollectionViewCompositionalLayoutConfiguration *)configuration;
- (instancetype)initWithLayoutSection:(NSCollectionLayoutSection *)section;
- (instancetype)initWithLayoutSectionProvider:(NSCollectionViewCompositionalLayoutSectionProvider)provider;
@end
