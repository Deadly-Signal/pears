// SPDX-License-Identifier: MIT
// Focused configuration, diffable snapshot and transition-layout behavior.
#import <AppKit/NSCollectionViewCompositionalLayout.h>
#import <AppKit/NSCollectionViewDiffableDataSource.h>
#import <AppKit/NSCollectionViewTransitionLayout.h>
#import <Foundation/NSString.h>

@interface NSIndexPath : NSObject
+ (instancetype)indexPathWithIndexes:(const NSUInteger *)indexes length:(NSUInteger)length;
@end

@interface PearsTransitionFixtureLayout : NSCollectionViewLayout
@property (nonatomic) NSRect itemFrame;
@end
@implementation PearsTransitionFixtureLayout
- (NSCollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(id)path
{
    NSCollectionViewLayoutAttributes *attributes =
        [NSCollectionViewLayoutAttributes layoutAttributesForItemWithIndexPath:path];
    attributes.frame = _itemFrame;
    return attributes;
}
- (NSSize)collectionViewContentSize { return _itemFrame.size; }
@end

int main(void)
{
    NSCollectionViewCompositionalLayoutConfiguration *configuration =
        [[NSCollectionViewCompositionalLayoutConfiguration alloc]
            initWithScrollDirection:1 interSectionSpacing:12.0
            boundarySupplementaryItems:@[] safeAreaReference:0];
    NSCollectionViewCompositionalLayoutConfiguration *clone = [configuration copy];
    if (clone.scrollDirection != 1 || clone.interSectionSpacing != 12.0 ||
        clone.boundarySupplementaryItems.count != 0)
        return 1;

    NSDiffableDataSourceSnapshot *snapshot = [[NSDiffableDataSourceSnapshot alloc] init];
    [snapshot appendSectionsWithIdentifiers:@[@"section"]];
    [snapshot appendItemsWithIdentifiers:@[@"first", @"second"]];
    if (snapshot.numberOfSections != 1 || snapshot.numberOfItems != 2 ||
        ![[snapshot itemIdentifiersInSectionWithIdentifier:@"section"][1] isEqual:@"second"])
        return 2;

    PearsTransitionFixtureLayout *before = [[PearsTransitionFixtureLayout alloc] init];
    PearsTransitionFixtureLayout *after = [[PearsTransitionFixtureLayout alloc] init];
    before.itemFrame = NSMakeRect(0, 0, 10, 10);
    after.itemFrame = NSMakeRect(20, 10, 30, 20);
    NSCollectionViewTransitionLayout *transition =
        [[NSCollectionViewTransitionLayout alloc] initWithCurrentLayout:before nextLayout:after];
    transition.transitionProgress = 0.5;
    NSUInteger indexes[1] = {0};
    id path = [NSIndexPath indexPathWithIndexes:indexes length:1];
    NSRect frame = [transition layoutAttributesForItemAtIndexPath:path].frame;
    if (frame.origin.x != 10 || frame.origin.y != 5 ||
        frame.size.width != 20 || frame.size.height != 15)
        return 3;
    return 0;
}
