// SPDX-License-Identifier: MIT
// Exercises layout-driven item materialization and reuse-independent geometry.
#import <AppKit/NSCollectionView.h>
#import <Foundation/NSString.h>

#import <Foundation/NSString.h>

@interface NSIndexPath : NSObject
+ (instancetype)indexPathWithIndexes:(const NSUInteger *)indexes length:(NSUInteger)length;
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
@end

@interface PearsCollectionLayoutAttributes : NSObject
@property (nonatomic) NSRect frame;
@end
@implementation PearsCollectionLayoutAttributes
@end

@interface PearsCollectionLayout : NSObject
@property (nonatomic) NSUInteger prepared;
- (id)layoutAttributesForItemAtIndexPath:(id)path;
@end
@implementation PearsCollectionLayout
- (void)prepareLayout { ++_prepared; }
- (id)layoutAttributesForItemAtIndexPath:(id)path
{
    NSUInteger item = [path indexAtPosition:[path length] - 1];
    PearsCollectionLayoutAttributes *attributes = [[PearsCollectionLayoutAttributes alloc] init];
    attributes.frame = NSMakeRect((double)item * 24.0, 0.0, 20.0, 18.0);
    return attributes;
}
@end

@interface PearsCollectionItem : NSObject
@end
@implementation PearsCollectionItem
@end

@interface PearsCollectionSource : NSObject <NSCollectionViewDataSource>
@end
@implementation PearsCollectionSource
- (NSInteger)collectionView:(id)view numberOfItemsInSection:(NSInteger)section
{ (void)view; return section == 0 ? 3 : 0; }
- (id)collectionView:(id)view itemForRepresentedObjectAtIndexPath:(id)path
{ (void)view; (void)path; return [[PearsCollectionItem alloc] init]; }
@end

int main(void)
{
    NSCollectionView *view = [[NSCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 100, 40)];
    PearsCollectionSource *source = [[PearsCollectionSource alloc] init];
    view.dataSource = source;
    PearsCollectionLayout *layout = [[PearsCollectionLayout alloc] init];
    view.collectionViewLayout = (id)layout;
    [view layout];
    NSUInteger indexes[1] = {2};
    id attributes = [view layoutAttributesForItemAtIndexPath:
        [NSIndexPath indexPathWithIndexes:indexes length:1]];
    NSRect frame = [attributes frame];
    if (layout.prepared == 0 || frame.origin.x != 48.0 ||
        frame.size.width != 20.0)
        return 1;
    [view moveRight:nil];
    if (![view.selectionIndexes containsIndex:0])
        return 2;
    [view selectItemAtIndexPath:
        [NSIndexPath indexPathWithIndexes:(NSUInteger[]){0} length:1]
                 scrollPosition:0];
    [view moveRight:nil];
    if (![view.selectionIndexes containsIndex:1])
        return 3;

    // With no custom layout, the built-in flow geometry remains queryable and
    // layout() must still run its visible-item pass.
    NSCollectionView *flowView =
        [[NSCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 100, 40)];
    flowView.dataSource = source;
    NSRect flowFrame = [flowView frameForItemAtIndex:0];
    [flowView layout];
    return flowFrame.size.width != 100.0 ||
        flowFrame.size.height != 100.0 ? 4 : 0;
}
