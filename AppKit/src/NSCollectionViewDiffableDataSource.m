// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewDiffableDataSource.h>
#import <Foundation/NSFoundationExtras.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>

@interface PearsDiffableState : NSObject {
@public
    __weak NSCollectionView *collectionView;
    NSCollectionViewDiffableItemProvider itemProvider;
    NSCollectionViewDiffableSupplementaryProvider supplementaryProvider;
    NSDiffableDataSourceSnapshot *snapshot;
}
@end
@implementation PearsDiffableState
- (void)dealloc
{
    itemProvider = nil;
    supplementaryProvider = nil;
}
@end

@implementation NSCollectionViewDiffableDataSource
- (instancetype)initWithCollectionView:(NSCollectionView *)view itemProvider:(NSCollectionViewDiffableItemProvider)provider
{
    self = [super init];
    if (self != nil) {
        PearsDiffableState *state = [[PearsDiffableState alloc] init];
        state->collectionView = view;
        state->itemProvider = [provider copy];
        state->snapshot = [[NSDiffableDataSourceSnapshot alloc] init];
        _impl = state;
        [view setDataSource:(id)self];
    }
    return self;
}
- (NSCollectionViewDiffableSupplementaryProvider)supplementaryViewProvider
{
    return ((PearsDiffableState *)_impl)->supplementaryProvider;
}
- (void)setSupplementaryViewProvider:(NSCollectionViewDiffableSupplementaryProvider)provider
{
    PearsDiffableState *state = _impl;
    state->supplementaryProvider = [provider copy];
}
- (NSDiffableDataSourceSnapshot *)snapshot { return [((PearsDiffableState *)_impl)->snapshot copy]; }
- (NSInteger)numberOfSectionsInCollectionView:(NSCollectionView *)view
{
    (void)view; return (NSInteger)((PearsDiffableState *)_impl)->snapshot.numberOfSections;
}
- (NSInteger)collectionView:(NSCollectionView *)view numberOfItemsInSection:(NSInteger)section
{
    (void)view;
    NSDiffableDataSourceSnapshot *snapshot = ((PearsDiffableState *)_impl)->snapshot;
    id sectionIdentifier = [snapshot sectionIdentifierForIndex:section];
    return sectionIdentifier != nil ? [snapshot numberOfItemsInSection:sectionIdentifier] : 0;
}
- (id)itemIdentifierForIndexPath:(id)path
{
    if (path == nil || ![path respondsToSelector:@selector(length)] || [path length] < 1) return nil;
    NSUInteger section = [path length] > 1 ? [path indexAtPosition:0] : 0;
    NSUInteger item = [path indexAtPosition:[path length] - 1];
    NSDiffableDataSourceSnapshot *snapshot = ((PearsDiffableState *)_impl)->snapshot;
    NSInteger sectionCount = snapshot.numberOfSections;
    if (section >= (NSUInteger)sectionCount) return nil;
    id sectionIdentifier = [snapshot sectionIdentifierForIndex:section];
    NSArray *items = [snapshot itemIdentifiersInSectionWithIdentifier:sectionIdentifier];
    if (item >= items.count) return nil;
    return items[item];
}
- (id)collectionView:(NSCollectionView *)view itemForRepresentedObjectAtIndexPath:(id)path
{
    PearsDiffableState *state = _impl;
    id identifier = [self itemIdentifierForIndexPath:path];
    return state->itemProvider != nil && identifier != nil ? state->itemProvider(view, path, identifier) : nil;
}
- (id)indexPathForItemIdentifier:(id)identifier
{
    NSDiffableDataSourceSnapshot *snapshot = ((PearsDiffableState *)_impl)->snapshot;
    NSInteger sectionCount = snapshot.numberOfSections;
    for (NSInteger section = 0; section < sectionCount; section++) {
        id sectionIdentifier = [snapshot sectionIdentifierForIndex:section];
        NSArray *items = [snapshot itemIdentifiersInSectionWithIdentifier:sectionIdentifier];
        NSUInteger item = [items indexOfObject:identifier];
        if (item != NSNotFound) {
            Class pathClass = objc_getClass("NSIndexPath");
            NSUInteger indexes[2] = {section, item};
            return pathClass != Nil ? ((id (*)(id, SEL, const NSUInteger *, NSUInteger))objc_msgSend)
                ((id)pathClass, @selector(indexPathWithIndexes:length:), indexes, 2) : nil;
        }
    }
    return nil;
}
- (id)collectionView:(NSCollectionView *)view viewForSupplementaryElementOfKind:(id)kind atIndexPath:(id)path
{
    PearsDiffableState *state = _impl;
    return state->supplementaryProvider != nil ? state->supplementaryProvider(view, kind, path) : nil;
}
- (void)applySnapshot:(NSDiffableDataSourceSnapshot *)snapshot animatingDifferences:(BOOL)animated
{
    [self applySnapshot:snapshot animatingDifferences:animated completion:nil];
}
- (void)applySnapshot:(NSDiffableDataSourceSnapshot *)snapshot animatingDifferences:(BOOL)animated
           completion:(void (^)(void))completion
{
    (void)animated;
    PearsDiffableState *state = _impl;
    state->snapshot = [snapshot copy] ?: [[NSDiffableDataSourceSnapshot alloc] init];
    [state->collectionView reloadData];
    if (completion != nil) completion();
}
@end
