// SPDX-License-Identifier: MIT
// Exercises bounded collection counts, content lookup, and selection state.
#import <AppKit/NSCollectionView.h>
#import <Foundation/NSString.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>

@interface NSIndexPath : NSObject
+ (instancetype)indexPathWithIndexes:(const NSUInteger *)indexes
                              length:(NSUInteger)length;
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
@end

@interface PearsCollectionFixtureSource : NSObject <NSCollectionViewDataSource>
@property (nonatomic) NSInteger secondSectionItemCount;
@property (nonatomic) NSUInteger itemRequestCount;
@end
@implementation PearsCollectionFixtureSource
- (NSInteger)numberOfSectionsInCollectionView:(id)view { (void)view; return 2; }
- (NSInteger)collectionView:(id)view numberOfItemsInSection:(NSInteger)section
{ (void)view; return section == 0 ? 3 : self.secondSectionItemCount; }
- (id)collectionView:(id)view itemForRepresentedObjectAtIndexPath:(id)path
{
    (void)view;
    ++self.itemRequestCount;
    NSIndexPath *indexPath = path;
    NSUInteger indexes[2] = {
        [indexPath indexAtPosition:0], [indexPath indexAtPosition:1]
    };
    return [NSString stringWithFormat:@"item-%lu-%lu",
        (unsigned long)indexes[0], (unsigned long)indexes[1]];
}
@end

@interface PearsSingleSectionSource : NSObject <NSCollectionViewDataSource>
@end
@implementation PearsSingleSectionSource
- (NSInteger)collectionView:(id)view numberOfItemsInSection:(NSInteger)section
{ (void)view; (void)section; return 2; }
- (id)collectionView:(id)view itemForRepresentedObjectAtIndexPath:(id)path
{ (void)view; (void)path; return @"single-section-item"; }
@end

@interface PearsCollectionLayoutAttributes : NSObject
@property (nonatomic) NSRect frame;
@end
@implementation PearsCollectionLayoutAttributes
@end

@interface PearsCollectionFixtureLayout : NSObject
@property (nonatomic) NSUInteger prepareCount;
- (id)layoutAttributesForItemAtIndexPath:(id)path;
@end
@implementation PearsCollectionFixtureLayout
- (void)prepareLayout { ++_prepareCount; }
- (id)layoutAttributesForItemAtIndexPath:(id)path
{
    NSIndexPath *indexPath = path;
    NSUInteger section = [indexPath length] == 1 ? 0 :
        [indexPath indexAtPosition:0];
    NSUInteger item = [indexPath indexAtPosition:[indexPath length] - 1];
    PearsCollectionLayoutAttributes *attributes =
        [[PearsCollectionLayoutAttributes alloc] init];
    attributes.frame = NSMakeRect((double)(section * 100 + item * 20),
                                  (double)(section * 10), 18.0, 12.0);
    return attributes;
}
@end

@interface PearsCollectionSelectionDelegate : NSObject <NSCollectionViewDelegate>
@property (nonatomic) NSUInteger selectedCount;
@property (nonatomic) NSUInteger deselectedCount;
@property (nonatomic) NSUInteger selectedCalls;
@property (nonatomic) NSUInteger deselectedCalls;
- (void)resetCounts;
- (void)collectionView:(id)view didSelectItemsAtIndexPaths:(NSSet *)paths;
- (void)collectionView:(id)view didDeselectItemsAtIndexPaths:(NSSet *)paths;
@end
@implementation PearsCollectionSelectionDelegate
- (void)resetCounts
{
    self.selectedCount = 0;
    self.deselectedCount = 0;
    self.selectedCalls = 0;
    self.deselectedCalls = 0;
}
- (void)collectionView:(id)view didSelectItemsAtIndexPaths:(NSSet *)paths
{ (void)view; ++self.selectedCalls; self.selectedCount += paths.count; }
- (void)collectionView:(id)view didDeselectItemsAtIndexPaths:(NSSet *)paths
{ (void)view; ++self.deselectedCalls; self.deselectedCount += paths.count; }
@end

@interface PearsReusableCollectionItem : NSObject {
    id _representedObject;
    NSUInteger _reuseCount;
}
- (void)setRepresentedObject:(id)object;
- (id)representedObject;
- (void)prepareForReuse;
- (NSUInteger)reuseCount;
@end
@implementation PearsReusableCollectionItem
- (void)setRepresentedObject:(id)object { _representedObject = object; }
- (id)representedObject { return _representedObject; }
- (void)prepareForReuse { ++_reuseCount; _representedObject = nil; }
- (NSUInteger)reuseCount { return _reuseCount; }
@end

int main(void)
{
    NSCollectionView *view = [[NSCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 300, 200)];
    PearsCollectionFixtureSource *source = [[PearsCollectionFixtureSource alloc] init];
    source.secondSectionItemCount = 2;
    view.dataSource = source;
    NSMutableArray *backgroundPalette = [[NSMutableArray alloc] initWithObjects:
        @"primary", @"secondary", nil];
    view.backgroundColors = backgroundPalette;
    [backgroundPalette addObject:@"mutated"];
    if (view.backgroundColors.count != 2 ||
        ![view.backgroundColors[0] isEqual:@"primary"] ||
        ![view.backgroundColors[1] isEqual:@"secondary"])
        return 26;
    NSArray *equivalentPalette = [[NSArray alloc] initWithObjects:
        @"primary", @"secondary", nil];
    view.backgroundColors = equivalentPalette;
    if (view.backgroundColors.count != 2)
        return 27;
    view.backgroundColors = nil;
    if (view.backgroundColors.count != 1)
        return 28;
    PearsCollectionSelectionDelegate *selectionDelegate =
        [[PearsCollectionSelectionDelegate alloc] init];
    view.delegate = selectionDelegate;
    view.allowsMultipleSelection = YES;
    if (view.numberOfSections != 2 || [view numberOfItemsInSection:1] != 2 ||
        [view numberOfItemsInSection:-1] != 0) return 1;
    NSUInteger firstPathIndexes[2] = {0, 2};
    NSUInteger secondPathIndexes[2] = {1, 1};
    NSIndexPath *firstPath = [NSIndexPath indexPathWithIndexes:firstPathIndexes length:2];
    NSIndexPath *secondPath = [NSIndexPath indexPathWithIndexes:secondPathIndexes length:2];
    view.selectionIndexPaths = [[NSSet alloc] initWithObjects:firstPath, secondPath, nil];
    if (view.selectionIndexes.count != 2 ||
        ![view.selectionIndexes containsIndex:2] ||
        ![view.selectionIndexes containsIndex:4] ||
        view.selectionIndexPaths.count != 2 ||
        ![[view itemAtIndexPath:secondPath] isEqual:@"item-1-1"])
        return 2;
    NSUInteger requestsBeforeInvalidPath = source.itemRequestCount;
    NSUInteger outsideSectionIndexes[2] = {2, 0};
    NSUInteger outsideItemIndexes[2] = {1, 2};
    NSIndexPath *outsideSection =
        [NSIndexPath indexPathWithIndexes:outsideSectionIndexes length:2];
    NSIndexPath *outsideItem =
        [NSIndexPath indexPathWithIndexes:outsideItemIndexes length:2];
    NSUInteger malformedIndexes[3] = {0, 0, 0};
    NSIndexPath *malformedPath =
        [NSIndexPath indexPathWithIndexes:malformedIndexes length:3];
    if ([view itemAtIndexPath:outsideSection] != nil ||
        [view itemAtIndexPath:outsideItem] != nil ||
        [view itemAtIndexPath:malformedPath] != nil ||
        source.itemRequestCount != requestsBeforeInvalidPath)
        return 22;
    if (selectionDelegate.selectedCount != 2)
        return 17;
    if (selectionDelegate.selectedCalls != 1)
        return 19;
    BOOL foundSecondSectionItem = NO;
    for (NSIndexPath *path in view.selectionIndexPaths) {
        if ([path length] == 2 && [path indexAtPosition:0] == 1 &&
            [path indexAtPosition:1] == 1)
            foundSecondSectionItem = YES;
    }
    if (!foundSecondSectionItem)
        return 16;
    [view deselectItemAtIndexPath:firstPath];
    if (view.selectionIndexes.count != 1 ||
        ![view.selectionIndexes containsIndex:4]) return 3;
    if (selectionDelegate.deselectedCount != 1)
        return 18;
    [view selectItemAtIndexPath:firstPath scrollPosition:0];
    if (view.selectionIndexes.count != 2) return 4;
    if (selectionDelegate.selectedCalls != 2)
        return 20;
    [selectionDelegate resetCounts];
    [view setSelectionIndexPaths:[[NSSet alloc] initWithObjects:
        firstPath, secondPath, nil]];
    if (selectionDelegate.selectedCalls != 1 ||
        selectionDelegate.deselectedCalls != 0 ||
        selectionDelegate.selectedCount != 1)
        return 21;
    NSUInteger newFirstSectionPathIndexes[2] = {0, 1};
    NSIndexPath *newFirstSectionPath =
        [NSIndexPath indexPathWithIndexes:newFirstSectionPathIndexes length:2];
    source.secondSectionItemCount = 1;
    [view reloadData];
    if (view.selectionIndexes.count != 1 ||
        ![view.selectionIndexPaths containsObject:newFirstSectionPath] ||
        [view.selectionIndexPaths containsObject:secondPath])
        return 5;
    view.allowsMultipleSelection = NO;
    if (view.selectionIndexes.count != 1 ||
        ![view.selectionIndexes containsIndex:1]) return 6;
    view.allowsEmptySelection = NO;
    view.selectionIndexes = nil;
    if (view.selectionIndexes.count != 1 ||
        ![view.selectionIndexes containsIndex:0]) return 7;
    view.selectable = NO;
    if (view.selectionIndexes.count != 0 || view.selectionIndexPaths.count != 0)
        return 8;

    NSCollectionView *singleSectionView =
        [[NSCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 100, 100)];
    PearsSingleSectionSource *singleSectionSource =
        [[PearsSingleSectionSource alloc] init];
    singleSectionView.dataSource = singleSectionSource;
    if (singleSectionView.numberOfSections != 1 ||
        [singleSectionView numberOfItemsInSection:0] != 2)
        return 9;
    PearsCollectionFixtureLayout *geometryLayout =
        [[PearsCollectionFixtureLayout alloc] init];
    singleSectionView.collectionViewLayout = (id)geometryLayout;
    NSRect secondItemFrame = [singleSectionView frameForItemAtIndex:1];
    if (secondItemFrame.origin.x != 20.0 ||
        secondItemFrame.origin.y != 0.0 ||
        secondItemFrame.size.width != 18.0 ||
        [singleSectionView frameForItemAtIndex:2].size.width != 0.0)
        return 24;
    [singleSectionView layout];
    if (geometryLayout.prepareCount != 1)
        return 25;
    NSUInteger singleIndexes[1] = {1};
    NSIndexPath *singlePath = [NSIndexPath indexPathWithIndexes:singleIndexes length:1];
    if (![[singleSectionView itemAtIndexPath:singlePath]
            isEqual:@"single-section-item"])
        return 10;
    [singleSectionView registerClass:[PearsReusableCollectionItem class]
            forItemWithReuseIdentifier:@"fixture-item"];
    id reusable = [singleSectionView makeItemWithIdentifier:@"fixture-item"
                                                forIndexPath:singlePath];
    if (reusable == nil ||
        ![[reusable representedObject] isEqual:@"single-section-item"])
        return 11;
    [singleSectionView reuseItem:reusable withIdentifier:@"fixture-item"];
    if ([reusable reuseCount] != 0)
        return 12;
    [singleSectionView reloadData];
    id afterReload = [singleSectionView makeItemWithIdentifier:@"fixture-item"
                                                    forIndexPath:singlePath];
    if (afterReload == nil || afterReload == reusable ||
        [reusable reuseCount] != 0 ||
        [afterReload reuseCount] != 0 ||
        ![[afterReload representedObject] isEqual:@"single-section-item"])
        return 23;
    [singleSectionView reuseItem:afterReload withIdentifier:@"fixture-item"];
    if ([singleSectionView makeItemWithIdentifier:@"fixture-item"
                                       forIndexPath:singlePath] != afterReload ||
        [afterReload reuseCount] != 1 ||
        ![[afterReload representedObject] isEqual:@"single-section-item"])
        return 12;
    NSUInteger invalidIndexes[2] = {1, 8};
    NSIndexPath *invalidPath = [NSIndexPath indexPathWithIndexes:invalidIndexes length:2];
    if ([singleSectionView makeItemWithIdentifier:@"fixture-item"
                                      forIndexPath:invalidPath] != nil)
        return 13;
    [singleSectionView registerClass:[PearsReusableCollectionItem class]
        forSupplementaryViewOfKind:@"header" withReuseIdentifier:@"fixture-view"];
    id header = [singleSectionView makeSupplementaryViewOfKind:@"header"
        withIdentifier:@"fixture-view" forIndexPath:singlePath];
    if (header == nil ||
        [singleSectionView makeSupplementaryViewOfKind:@"footer"
            withIdentifier:@"fixture-view" forIndexPath:singlePath] != nil)
        return 14;
    [singleSectionView reuseSupplementaryView:header forElementKind:@"header"
        withIdentifier:@"fixture-view"];
    if ([header reuseCount] != 0 ||
        [singleSectionView dequeueReusableSupplementaryViewOfKind:@"header"
            withReuseIdentifier:@"fixture-view" forIndexPath:singlePath] != header ||
        [header reuseCount] != 1)
        return 15;
    return 0;
}
