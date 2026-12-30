// SPDX-License-Identifier: MIT
// Exercises bounded collection counts, content lookup, and selection state.
#import <AppKit/NSCollectionView.h>

@interface PearsCollectionFixtureSource : NSObject <NSCollectionViewDataSource>
@end
@implementation PearsCollectionFixtureSource
- (NSInteger)numberOfSectionsInCollectionView:(id)view { (void)view; return 2; }
- (NSInteger)collectionView:(id)view numberOfItemsInSection:(NSInteger)section
{ (void)view; return section == 0 ? 3 : 2; }
@end

int main(void)
{
    NSCollectionView *view = [[NSCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200)];
    PearsCollectionFixtureSource *source = [[PearsCollectionFixtureSource alloc] init];
    view.dataSource = source;
    view.allowsMultipleSelection = YES;
    NSIndexSet *selection = [NSIndexSet indexSetWithIndex:3];
    view.selectionIndexes = selection;
    if (view.numberOfSections != 2 || [view numberOfItemsInSection:1] != 2 ||
        view.selectionIndexes.count != 1) return 1;
    view.allowsMultipleSelection = NO;
    if (view.selectionIndexes.count != 1) return 2;
    view.selectable = NO;
    if (view.selectionIndexes.count != 0) return 3;
    return 0;
}
