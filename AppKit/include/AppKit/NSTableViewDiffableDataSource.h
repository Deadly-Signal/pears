// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <AppKit/NSTableView.h>

@class NSDictionary, NSTableColumn, NSView;

NS_ASSUME_NONNULL_BEGIN

@interface NSDiffableDataSourceSnapshot : NSObject <NSCopying> {
@private
    NSArray *_sectionIdentifiers;
    NSArray *_itemIdentifiers;
    NSDictionary *_itemsBySection;
}
- (void)appendSectionsWithIdentifiers:(NSArray *)identifiers;
- (void)appendItemsWithIdentifiers:(NSArray *)identifiers;
- (void)appendItemsWithIdentifiers:(NSArray *)identifiers
          intoSectionWithIdentifier:(id)sectionIdentifier;
- (void)deleteAllItems;
- (void)deleteItemsWithIdentifiers:(NSArray *)identifiers;
- (void)deleteSectionsWithIdentifiers:(NSArray *)identifiers;
- (void)moveItemWithIdentifier:(id)identifier
         beforeItemWithIdentifier:(id)destination;
- (void)moveItemWithIdentifier:(id)identifier
          afterItemWithIdentifier:(id)destination;
- (void)reloadItemsWithIdentifiers:(NSArray *)identifiers;
- (void)reconfigureItemsWithIdentifiers:(NSArray *)identifiers;
@property (nonatomic, readonly) NSArray *sectionIdentifiers;
@property (nonatomic, readonly) NSArray *itemIdentifiers;
@property (nonatomic, readonly) NSInteger numberOfSections;
- (NSInteger)numberOfItems;
- (NSInteger)numberOfItemsInSection:(id)sectionIdentifier;
- (id)sectionIdentifierForIndex:(NSInteger)index;
- (id)sectionIdentifierForItemIdentifier:(id)itemIdentifier;
- (NSInteger)indexOfItemIdentifier:(id)itemIdentifier;
- (NSArray *)itemIdentifiersInSectionWithIdentifier:(id)sectionIdentifier;
@end

typedef NSDiffableDataSourceSnapshot NSTableViewDiffableDataSourceSnapshot;

typedef NSView * _Nullable (^NSTableViewDiffableCellProvider)(
    NSTableView *tableView, NSTableColumn *tableColumn, NSInteger row,
    id itemIdentifier);
typedef NSView * _Nullable (^NSTableViewDiffableRowViewProvider)(
    NSTableView *tableView, NSInteger row, id itemIdentifier);
typedef void (^NSTableViewDiffableSnapshotCompletion)(void);

@interface NSTableViewDiffableDataSource : NSObject <NSTableViewDataSource> {
@private
    NSTableView *_tableView;
    id _impl;
    id _cellViewProvider;
    id _rowViewProvider;
    id _sectionHeaderViewProvider;
    unsigned long long _defaultRowAnimation;
}
- (instancetype)initWithTableView:(NSTableView *)tableView
                      cellProvider:(NSTableViewDiffableCellProvider)cellProvider;
- (NSDiffableDataSourceSnapshot *)snapshot;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot *)snapshot
    animatingDifferences:(BOOL)animatingDifferences;
- (void)applySnapshot:(NSDiffableDataSourceSnapshot *)snapshot
    animatingDifferences:(BOOL)animatingDifferences
             completion:(NSTableViewDiffableSnapshotCompletion)completion;
- (id)itemIdentifierForRow:(NSInteger)row;
- (NSInteger)rowForItemIdentifier:(id)itemIdentifier;
- (NSInteger)rowForSectionIdentifier:(id)sectionIdentifier;
- (id)sectionIdentifierForRow:(NSInteger)row;
- (NSView *)_tableView:(NSTableView *)tableView
 viewForTableColumn:(NSTableColumn *)column row:(NSInteger)row;
- (NSView *)_tableView:(NSTableView *)tableView rowViewForRow:(NSInteger)row;
@property (nonatomic, copy) NSTableViewDiffableRowViewProvider rowViewProvider;
@property (nonatomic, copy) id sectionHeaderViewProvider;
@property (nonatomic) unsigned long long defaultRowAnimation;
@end

NS_ASSUME_NONNULL_END
