// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSCollectionView.h>
#import <AppKit/NSTableViewDiffableDataSource.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSObject.h>

@class NSCollectionViewDiffableDataSource;
typedef id (^NSCollectionViewDiffableItemProvider)(NSCollectionView *collectionView, id indexPath, id itemIdentifier);
typedef id (^NSCollectionViewDiffableSupplementaryProvider)(NSCollectionView *collectionView, id kind, id indexPath);

@interface NSCollectionViewDiffableDataSource : NSObject <NSCollectionViewDataSource> {
@private
    id _impl;
}
@property (nonatomic, copy) NSCollectionViewDiffableSupplementaryProvider supplementaryViewProvider;
- (instancetype)initWithCollectionView:(NSCollectionView *)collectionView
                           itemProvider:(NSCollectionViewDiffableItemProvider)provider;
- (NSDiffableDataSourceSnapshot *)snapshot;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot *)snapshot animatingDifferences:(BOOL)animated;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot *)snapshot animatingDifferences:(BOOL)animated
           completion:(void (^)(void))completion;
- (id)itemIdentifierForIndexPath:(id)indexPath;
- (id)indexPathForItemIdentifier:(id)identifier;
@end
