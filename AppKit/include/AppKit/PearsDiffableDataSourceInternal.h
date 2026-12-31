// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSCollectionView.h>
#import <AppKit/NSCollectionViewCompositionalLayout.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSOrderedSet.h>
#import <Foundation/NSUUID.h>
#import <Foundation/NSFoundationExtras.h>

@class _NSDiffableDataSourceState, __NSDiffableDataSource, _NSDiffableDataSourceViewUpdater;

@interface _NSDiffableDataSource : NSObject {
@protected __NSDiffableDataSource *_dsImpl;
}
- (instancetype)init;
- (id)snapshot;
- (long long)numberOfItems;
- (long long)numberOfSections;
- (NSArray *)sectionIdentifiers;
- (NSArray *)itemIdentifiers;
- (void)applySnapshot:(id)snapshot;
- (void)applyDifferencesFromSnapshot:(id)snapshot;
- (void)applyDifferencesFromSnapshot:(id)snapshot completion:(void (^)(void))completion;
- (void)reloadFromSnapshot:(id)snapshot;
- (void)reloadFromSnapshot:(id)snapshot completion:(void (^)(void))completion;
- (id)itemIdentifierForIndexPath:(NSIndexPath *)path;
- (id)indexPathForItemIdentifier:(id)identifier;
@end

@interface _NSDiffableDataSourceSnapshot : _NSDiffableDataSource
- (id)dsImpl;
@end
@interface _NSDiffableDataSourceSnapshotter : _NSDiffableDataSource
@end

@interface _NSDiffableDataSourceState : NSObject <NSCopying> {
@protected NSUUID *_generationID; NSOrderedSet *_identifiers; NSOrderedSet *_sections; id _dataSourceSnapshot;
}
@property(readonly) NSUUID *generationID;
@property(readonly) NSOrderedSet *identifiers;
@property(readonly) NSOrderedSet *sections;
@property(readonly) id dataSourceSnapshot;
@property(readonly) long long numberOfItems;
@property(readonly) long long numberOfSections;
@property(readonly) NSArray *sectionIdentifiers;
@property(readonly) NSArray *itemIdentifiers;
- (instancetype)initWithGenerationID:(NSUUID *)generation identifiers:(NSOrderedSet *)identifiers sections:(NSOrderedSet *)sections dataSourceSnapshot:(id)snapshot;
- (id)itemIdentifierForIndexPath:(NSIndexPath *)path;
- (id)sectionIdentifierForIndex:(long long)index;
- (long long)indexOfItemIdentifier:(id)identifier;
- (long long)indexOfSectionIdentifier:(id)identifier;
- (long long)numberOfItemsInSection:(id)section;
- (NSArray *)itemIdentifiersInSectionWithIdentifier:(id)section;
@end

@interface _NSDiffableDataSourceDiffer : NSObject {
@private _NSDiffableDataSourceState *_beforeDataSourceState; _NSDiffableDataSourceState *_afterDataSourceState;
}
@property(retain) _NSDiffableDataSourceState *beforeDataSourceState;
@property(retain) _NSDiffableDataSourceState *afterDataSourceState;
+ (instancetype)differWithBeforeDataSourceState:(_NSDiffableDataSourceState *)before afterDataSourceState:(_NSDiffableDataSourceState *)after;
- (NSArray *)computeUpdates;
@end

@interface _NSDiffableDataSourceViewUpdater : NSObject {
@private signed char _hasPerformedInitialUpdate; __weak id _updatesSink; __weak NSCollectionView *_nsCollectionView; long long _sinkKind; id _dataSourceSnapshot;
}
@property(weak) id updatesSink;
@property(weak) NSCollectionView *nsCollectionView;
@property long long sinkKind;
@property(retain) id dataSourceSnapshot;
@property signed char hasPerformedInitialUpdate;
- (instancetype)initWithNSCollectionView:(NSCollectionView *)view;
- (instancetype)initWithCollectionViewUpdatesSink:(id)sink;
@end

@interface __NSDiffableDataSource : NSObject <NSCollectionViewDataSource> {
@private
 NSCollectionView *_nsCollectionView;
 id _nsSupplementaryViewProvider;
 id _collectionViewItemProvider;
 id _nsCollectionViewItemReuseIdentifierProvider;
 id _nsCollectionViewItemConfigurationHandler;
 _NSDiffableDataSourceViewUpdater *_viewUpdater;
 id _applyQueue;
 long long _outstandingApplyCount;
 id _snapshotQueue;
 unsigned long long _mutationQueueSource;
 _NSDiffableDataSourceState *_state;
}
- (instancetype)initWithNSCollectionView:(NSCollectionView *)view itemProvider:(id)provider;
- (id)snapshot;
- (void)applySnapshot:(id)snapshot;
- (void)applyDifferencesFromSnapshot:(id)snapshot animatingDifferences:(BOOL)animated completion:(void (^)(void))completion;
- (void)reloadFromSnapshot:(id)snapshot completion:(void (^)(void))completion;
@end

@interface __NSDiffableDataSourceSnapshot : NSObject <NSCopying> {
@private _NSDiffableDataSourceState *_state; NSMutableArray *_pendingSnapshotUpdates; id _commitSemaphore;
}
@property(readonly) _NSDiffableDataSourceState *state;
@property(readonly) long long numberOfItems;
@property(readonly) long long numberOfSections;
@property(readonly) NSArray *sectionIdentifiers;
@property(readonly) NSArray *itemIdentifiers;
- (instancetype)init;
- (id)copyWithZone:(NSZone *)zone;
- (void)appendSectionsWithIdentifiers:(NSArray *)identifiers;
- (void)appendItemsWithIdentifiers:(NSArray *)identifiers;
- (void)appendItemsWithIdentifiers:(NSArray *)identifiers intoSectionWithIdentifier:(id)section;
- (void)deleteAllItems;
- (void)deleteItemsWithIdentifiers:(NSArray *)identifiers;
- (void)deleteSectionsWithIdentifiers:(NSArray *)identifiers;
@end

@interface _NSCollectionViewCompositionalLayoutMutableConfiguration : NSObject <NSCopying> {
@private long long _scrollDirection; double _interSectionSpacing; NSArray *_boundarySupplementaryItems;
}
@property long long scrollDirection;
@property double interSectionSpacing;
@property(copy) NSArray *boundarySupplementaryItems;
+ (instancetype)defaultConfiguration;
- (instancetype)initWithScrollDirection:(long long)direction interSectionSpacing:(double)spacing boundarySupplememtaryItems:(NSArray *)items;
- (id)_apiRepresentation;
@end

@interface _NSCollectionViewCompositionalLayout : NSCollectionViewCompositionalLayout {
@private long long _scrollDirection; NSArray *_boundarySupplementaryItems; NSArray *_supplementaryItems;
}
@property(readonly) long long scrollDirection;
@property(copy) NSArray *boundarySupplementaryItems;
@property(copy) NSArray *supplementaryItems;
- (instancetype)initWithLayoutSection:(id)section;
- (instancetype)initWithLayoutSection:(id)section configuration:(id)configuration;
- (instancetype)initWithLayoutSectionProvider:(id)provider;
- (instancetype)initWithLayoutSectionProvider:(id)provider configuration:(id)configuration;
@end

@interface _NSCollectionViewDiffableDataSource : _NSDiffableDataSourceSnapshotter {
@private id _supplementaryReuseIdentifierProvider; id _supplementaryConfigurationHandler;
}
@property(copy) id supplementaryViewProvider;
@property(weak, readonly) NSCollectionView *collectionView;
@property(copy) id supplementaryReuseIdentifierProvider;
@property(copy) id supplementaryConfigurationHandler;
- (instancetype)initWithCollectionView:(NSCollectionView *)view itemProvider:(id)provider;
@end

@interface _NSCollectionViewFeedbackLoopDebugger : NSObject {
@private id currentlyTrackedChangeRecords; id invalidationRecords; id updateVisibleCellsRecords;
}
- (void)recordGenericChangeWithMessage:(id)message;
- (void)recordInvalidationWithContext:(id)context;
- (void)recordUpdateVisibleCellsScheduledWithCallStack:(id)stack;
- (void)printCollectedRecordsAndRaiseException:(id)exception;
@end

@interface _NSGenericCollectionViewUpdateItem : NSObject <NSCopying> {
@private NSIndexPath *_initialIndexPath; NSIndexPath *_finalIndexPath; long long _action; signed char _isAppendingSectionInsert; signed char _shouldReconfigure; NSUUID *_identifier;
}
@property(readonly) NSIndexPath *indexPathBeforeUpdate;
@property(readonly) NSIndexPath *indexPathAfterUpdate;
@property(readonly) long long action;
@property(readonly, getter=_isSectionOperation) signed char isSectionOperation;
@property(readonly, getter=_indexPath) NSIndexPath *indexPath;
@property(retain) NSUUID *identifier;
@property signed char isAppendingSectionInsert;
@property(getter=_shouldReconfigure, setter=_setShouldReconfigure:) signed char shouldReconfigure;
@property(retain, getter=_newIndexPath, setter=_setNewIndexPath:) NSIndexPath *newIndexPath;
- (instancetype)initWithAction:(long long)action forIndexPath:(NSIndexPath *)path;
- (instancetype)initWithInitialIndexPath:(NSIndexPath *)initial finalIndexPath:(NSIndexPath *)final updateAction:(long long)action;
- (instancetype)initWithNSCollectionViewUpdateItem:(id)item;
- (signed char)isEqualToUpdate:(id)item;
- (id)revertedUpdate;
@end
