// SPDX-License-Identifier: MIT
#import <AppKit/PearsDiffableDataSourceInternal.h>
#import <Foundation/NSArray.h>

int main(void)
{
    __NSDiffableDataSourceSnapshot *snapshot = [[__NSDiffableDataSourceSnapshot alloc] init];
    [snapshot appendSectionsWithIdentifiers:@[@"main"]];
    [snapshot appendItemsWithIdentifiers:@[@"one", @"two"]];
    if (snapshot.numberOfSections != 1 || snapshot.numberOfItems != 2) return 1;
    _NSGenericCollectionViewUpdateItem *update = [[_NSGenericCollectionViewUpdateItem alloc] initWithAction:1 forIndexPath:nil];
    if (update.action != 1) return 2;
    _NSCollectionViewCompositionalLayoutMutableConfiguration *configuration = [_NSCollectionViewCompositionalLayoutMutableConfiguration defaultConfiguration];
    configuration.interSectionSpacing = 8.0;
    return configuration.interSectionSpacing == 8.0 ? 0 : 3;
}
