// SPDX-License-Identifier: MIT
// Checks per-section incremental count and selection remapping.
#import <AppKit/NSCollectionView.h>
#import <Foundation/NSString.h>
#import <Foundation/NSSet.h>

@interface NSIndexPath : NSObject
+ (instancetype)indexPathWithIndexes:(const NSUInteger *)indexes
                              length:(NSUInteger)length;
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
@end

@interface PearsUpdateSource : NSObject <NSCollectionViewDataSource> {
@public
    NSUInteger firstSectionCount;
}
@end

@implementation PearsUpdateSource
- (NSInteger)numberOfSectionsInCollectionView:(id)view
{
    (void)view;
    return 2;
}
- (NSInteger)collectionView:(id)view numberOfItemsInSection:(NSInteger)section
{
    (void)view;
    return section == 0 ? (NSInteger)firstSectionCount : 2;
}
- (id)collectionView:(id)view itemForRepresentedObjectAtIndexPath:(id)path
{
    (void)view;
    (void)path;
    return [[NSObject alloc] init];
}
@end

int main(void)
{
    NSCollectionView *view =
        [[NSCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 80, 40)];
    PearsUpdateSource *source = [[PearsUpdateSource alloc] init];
    source->firstSectionCount = 2;
    view.dataSource = source;

    NSUInteger selectedIndexes[2] = {1, 0};
    id selectedPath = [NSIndexPath indexPathWithIndexes:selectedIndexes length:2];
    [view selectItemAtIndexPath:selectedPath scrollPosition:0];

    source->firstSectionCount = 3;
    NSUInteger insertedIndexes[2] = {0, 1};
    id insertedPath = [NSIndexPath indexPathWithIndexes:insertedIndexes length:2];
    [view insertItemsAtIndexPaths:[NSSet setWithObject:insertedPath]];
    if ([view numberOfItemsInSection:0] != 3 ||
        ![view.selectionIndexPaths containsObject:selectedPath])
        return 1;

    source->firstSectionCount = 2;
    [view deleteItemsAtIndexPaths:[NSSet setWithObject:insertedPath]];
    if ([view numberOfItemsInSection:0] != 2 ||
        ![view.selectionIndexPaths containsObject:selectedPath])
        return 2;
    return 0;
}
