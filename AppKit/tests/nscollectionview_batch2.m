// SPDX-License-Identifier-Identifier: MIT
// Focused checks for selection highlighting, reuse validation, and invalidation.
#import <AppKit/NSCollectionView.h>
#import <Foundation/NSString.h>
#import <Foundation/NSSet.h>

@interface NSIndexPath : NSObject
+ (instancetype)indexPathWithIndexes:(const NSUInteger *)indexes
                              length:(NSUInteger)length;
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
@end

@interface Batch2Item : NSObject
@property(nonatomic) id representedObject;
@property(nonatomic) NSInteger highlightState;
@property NSUInteger reuseCount;
- (void)prepareForReuse;
@end
@implementation Batch2Item
- (void)prepareForReuse { ++_reuseCount; }
- (void)setHighlightState:(NSInteger)value { _highlightState = value; }
@end

@interface Batch2Layout : NSObject
@property NSUInteger invalidations;
- (id)layoutAttributesForItemAtIndexPath:(id)path;
@end
@implementation Batch2Layout
- (void)invalidateLayout { ++_invalidations; }
- (id)layoutAttributesForItemAtIndexPath:(id)path
{
    (void)path;
    return nil;
}
@end

int main(void)
{
    NSCollectionView *view =
        [[NSCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 100, 40)];
    view.content = @[@"one", @"two"];
    Batch2Layout *layout = [[Batch2Layout alloc] init];
    view.collectionViewLayout = (id)layout;
    if (layout.invalidations == 0)
        return 1;
    NSUInteger indexes[2] = {0, 0};
    id path = [NSIndexPath indexPathWithIndexes:indexes length:2];
    [view registerClass:[Batch2Item class] forItemWithReuseIdentifier:@"item"];
    Batch2Item *item = [view makeItemWithIdentifier:@"item" forIndexPath:path];
    if (item == nil || ![item.representedObject isEqual:@"one"])
        return 2;
    [view reuseItem:item withIdentifier:@"item"];
    Batch2Item *reused = [view makeItemWithIdentifier:@"item" forIndexPath:path];
    if (reused != item || reused.reuseCount != 1)
        return 3;
    [view setSelectionIndexPaths:[NSSet setWithObject:path]];
    if (![view.selectionIndexPaths containsObject:path])
        return 4;
    [view invalidateCollectionViewLayout];
    if (layout.invalidations < 2)
        return 5;
    return 0;
}
