// SPDX-License-Identifier: MIT
#import <AppKit/NSPageController.h>
#import <AppKit/NSCollectionView.h>
#import <Foundation/NSTimer.h>

@interface NSPageController (AnimationBatchTesting)
- (void)_navigateToIndex:(long long)index animated:(signed char)animated;
@end

@interface BatchIndexPath : NSObject
+ (instancetype)indexPathWithIndexes:(const NSUInteger *)indexes length:(NSUInteger)length;
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
@end

@implementation BatchIndexPath {
    NSUInteger _length;
    NSUInteger _index;
}
+ (instancetype)indexPathWithIndexes:(const NSUInteger *)indexes length:(NSUInteger)length
{
    BatchIndexPath *path = [[self alloc] init];
    if (path != nil && indexes != NULL && length > 0) {
        path->_length = 1;
        path->_index = indexes[0];
    }
    return path;
}
- (NSUInteger)length { return _length; }
- (NSUInteger)indexAtPosition:(NSUInteger)position
{
    return position == 0 ? _index : NSNotFound;
}
@end

@interface BatchLayoutAttributes : NSObject
@property NSRect frame;
@end
@implementation BatchLayoutAttributes
@end

@interface BatchLayout : NSObject
@property NSUInteger invalidations;
@property NSUInteger preparations;
- (id)layoutAttributesForItemAtIndexPath:(id)path;
@end
@implementation BatchLayout
- (void)invalidateLayout { ++_invalidations; }
- (void)prepareLayout { ++_preparations; }
- (id)layoutAttributesForItemAtIndexPath:(id)path
{
    (void)path;
    BatchLayoutAttributes *attributes = [[BatchLayoutAttributes alloc] init];
    attributes.frame = NSMakeRect(0, 0, 10, 10);
    return attributes;
}
@end

int main(void)
{
    NSPageController *pages = [[NSPageController alloc] init];
    pages.arrangedObjects = @[@"first", @"second"];
    [pages _navigateToIndex:1 animated:1];
    [pages completeTransition];

    NSCollectionView *collection =
        [[NSCollectionView alloc] initWithFrame:NSMakeRect(0, 0, 40, 30)];
    BatchLayout *layout = [[BatchLayout alloc] init];
    collection.collectionViewLayout = (id)layout;
    collection.content = @[@"a", @"b"];
    [collection layout];
    NSUInteger indexes[1] = {1};
    id path = [BatchIndexPath indexPathWithIndexes:indexes length:1];
    [collection selectItemAtIndexPath:path scrollPosition:0];
    [collection invalidateCollectionViewLayout];
    [collection layout];
    return layout.invalidations < 2 || layout.preparations == 0 ||
        collection.selectionIndexes.count != 1 ? 1 : 0;
}
