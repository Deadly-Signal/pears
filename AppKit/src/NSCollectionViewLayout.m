// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewLayout.h>
#import <AppKit/NSCollectionViewFlowLayout.h>
#import <AppKit/NSCollectionView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>

@protocol PearsLayoutIndexPath
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
@end

@implementation NSCollectionViewLayoutAttributes
@synthesize frame = _frame, indexPath = _indexPath;
@synthesize representedElementKind = _representedElementKind;
@synthesize zIndex = _zIndex, hidden = _hidden;

+ (instancetype)layoutAttributesForItemWithIndexPath:(id)path
{
    NSCollectionViewLayoutAttributes *attributes = [[self alloc] init];
    attributes.indexPath = path;
    return attributes;
}

+ (instancetype)layoutAttributesForSupplementaryViewOfKind:(id)kind
                                                withIndexPath:(id)path
{
    NSCollectionViewLayoutAttributes *attributes = [[self alloc] init];
    attributes.representedElementKind = kind;
    attributes.indexPath = path;
    return attributes;
}

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSCollectionViewLayoutAttributes *copy = [[[self class] alloc] init];
    copy.frame = _frame;
    copy.indexPath = _indexPath;
    copy.representedElementKind = _representedElementKind;
    copy.zIndex = _zIndex;
    copy.hidden = _hidden;
    return copy;
}
@end

@implementation NSCollectionViewLayoutInvalidationContext
@synthesize invalidateEverything = _invalidateEverything;
@synthesize invalidateDataSourceCounts = _invalidateDataSourceCounts;
@synthesize invalidatedItemIndexPaths = _invalidatedItemIndexPaths;
@synthesize invalidatedSupplementaryIndexPaths = _invalidatedSupplementaryIndexPaths;

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _invalidatedItemIndexPaths = @[];
        _invalidatedSupplementaryIndexPaths = @[];
    }
    return self;
}

- (void)invalidateItemsAtIndexPaths:(NSArray *)paths
{
    _invalidatedItemIndexPaths = [paths copy] ?: @[];
}
@end

@implementation NSCollectionViewLayout
@synthesize collectionView = _collectionView;

- (void)setCollectionView:(NSCollectionView *)collectionView
{
    _collectionView = collectionView;
    [self invalidateLayout];
}
- (void)prepareLayout { _prepared = YES; }
- (void)invalidateLayout { _prepared = NO; }
- (void)invalidateLayoutWithContext:(NSCollectionViewLayoutInvalidationContext *)context
{
    if (context.invalidateEverything)
        [self invalidateLayout];
}
- (NSCollectionViewLayoutInvalidationContext *)invalidationContextForBoundsChange:(NSRect)bounds
{
    (void)bounds;
    return [[NSCollectionViewLayoutInvalidationContext alloc] init];
}
- (NSArray *)layoutAttributesForElementsInRect:(NSRect)rect
{
    (void)rect;
    return @[];
}
- (NSCollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(id)path
{
    (void)path;
    return nil;
}
- (NSCollectionViewLayoutAttributes *)layoutAttributesForSupplementaryViewOfKind:(id)kind
                                                                      atIndexPath:(id)path
{
    (void)kind;
    (void)path;
    return nil;
}
- (NSSize)collectionViewContentSize
{
    return _collectionView != nil ? [_collectionView bounds].size : NSZeroSize;
}
- (NSPoint)targetContentOffsetForProposedContentOffset:(NSPoint)proposed
                                     withScrollingVelocity:(NSPoint)velocity
{
    (void)velocity;
    return proposed;
}
@end

@interface NSCollectionViewFlowLayout ()
- (NSArray *)_sectionCounts;
- (NSSize)_effectiveItemSize;
- (NSRect)_frameForSection:(NSUInteger)section item:(NSUInteger)item;
@end

@implementation NSCollectionViewFlowLayout
@synthesize itemSize = _itemSize, headerReferenceSize = _headerReferenceSize;
@synthesize footerReferenceSize = _footerReferenceSize, estimatedItemSize = _estimatedItemSize;
@synthesize sectionInset = _sectionInset;
@synthesize minimumLineSpacing = _minimumLineSpacing;
@synthesize minimumInteritemSpacing = _minimumInteritemSpacing;
@synthesize scrollDirection = _scrollDirection;
@synthesize sectionHeadersPinToVisibleBounds = _sectionHeadersPinToVisibleBounds;
@synthesize sectionFootersPinToVisibleBounds = _sectionFootersPinToVisibleBounds;

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _itemSize = NSMakeSize(100.0, 100.0);
        _minimumLineSpacing = 10.0;
        _minimumInteritemSpacing = 10.0;
        _scrollDirection = NSCollectionViewScrollDirectionVertical;
    }
    return self;
}

- (NSArray *)_sectionCounts
{
    NSMutableArray *counts = [[NSMutableArray alloc] init];
    NSInteger sections = 1;
    id source = [_collectionView dataSource];
    SEL sectionsSEL = @selector(numberOfSectionsInCollectionView:);
    if ([source respondsToSelector:sectionsSEL])
        sections = ((NSInteger (*)(id, SEL, id))objc_msgSend)(source, sectionsSEL, _collectionView);
    if (sections < 0)
        sections = 0;
    for (NSInteger section = 0; section < sections; ++section) {
        NSInteger count = [_collectionView numberOfItemsInSection:section];
        [counts addObject:@(count > 0 ? (NSUInteger)count : 0)];
    }
    return counts;
}

- (NSSize)_effectiveItemSize
{
    NSSize size = _itemSize;
    if (size.width <= 0.0) size.width = 100.0;
    if (size.height <= 0.0) size.height = 100.0;
    return size;
}

- (void)prepareLayout
{
    [super prepareLayout];
}

- (NSRect)_frameForSection:(NSUInteger)section item:(NSUInteger)item
{
    if (_collectionView == nil)
        return NSZeroRect;
    NSArray *counts = [self _sectionCounts];
    if (section >= counts.count || item >= [counts[section] unsignedIntegerValue])
        return NSZeroRect;
    NSRect bounds = [_collectionView bounds];
    NSSize size = [self _effectiveItemSize];
    double cursor = 0.0;
    for (NSUInteger current = 0; current < counts.count; ++current) {
        NSUInteger count = [counts[current] unsignedIntegerValue];
        double leading = _sectionInset.height;
        double trailing = _sectionInset.height;
        if (_scrollDirection == NSCollectionViewScrollDirectionVertical) {
            cursor += leading + _headerReferenceSize.height;
            double available = bounds.size.width - _sectionInset.width * 2.0;
            NSUInteger columns = available > 0.0
                ? (NSUInteger)((available + _minimumInteritemSpacing) /
                               (size.width + _minimumInteritemSpacing)) : 1;
            if (columns == 0) columns = 1;
            if (current == section) {
                NSUInteger row = item / columns, column = item % columns;
                double x = _sectionInset.width +
                    (double)column * (size.width + _minimumInteritemSpacing);
                double y = bounds.size.height - cursor - (double)row *
                    (size.height + _minimumLineSpacing) - size.height;
                return NSMakeRect(x, y, size.width, size.height);
            }
            NSUInteger rows = count / columns + (count % columns != 0);
            cursor += (double)rows * size.height +
                (rows > 0 ? (double)(rows - 1) * _minimumLineSpacing : 0.0) +
                _footerReferenceSize.height + trailing;
        } else {
            cursor += _sectionInset.width + _headerReferenceSize.width;
            double available = bounds.size.height - _sectionInset.height * 2.0;
            NSUInteger rows = available > 0.0
                ? (NSUInteger)((available + _minimumInteritemSpacing) /
                               (size.height + _minimumInteritemSpacing)) : 1;
            if (rows == 0) rows = 1;
            if (current == section) {
                NSUInteger column = item / rows, row = item % rows;
                double x = cursor + (double)column *
                    (size.width + _minimumLineSpacing);
                double y = bounds.size.height - _sectionInset.height -
                    (double)row * (size.height + _minimumInteritemSpacing) -
                    size.height;
                return NSMakeRect(x, y, size.width, size.height);
            }
            NSUInteger columns = count / rows + (count % rows != 0);
            cursor += (double)columns * size.width +
                (columns > 0 ? (double)(columns - 1) * _minimumLineSpacing : 0.0) +
                _footerReferenceSize.width + _sectionInset.width;
        }
    }
    return NSZeroRect;
}

- (NSCollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(id)path
{
    if (path == nil || ![path respondsToSelector:@selector(length)])
        return nil;
    id<PearsLayoutIndexPath> indexPath = path;
    if ([indexPath length] < 1 ||
        ![path respondsToSelector:@selector(indexAtPosition:)])
        return nil;
    NSUInteger section = [indexPath length] > 1
        ? [indexPath indexAtPosition:0] : 0;
    NSUInteger item = [indexPath indexAtPosition:[indexPath length] - 1];
    NSRect frame = [self _frameForSection:section item:item];
    if (NSIsEmptyRect(frame))
        return nil;
    NSCollectionViewLayoutAttributes *attributes =
        [NSCollectionViewLayoutAttributes layoutAttributesForItemWithIndexPath:path];
    attributes.frame = frame;
    return attributes;
}

- (NSArray *)layoutAttributesForElementsInRect:(NSRect)rect
{
    NSMutableArray *result = [[NSMutableArray alloc] init];
    NSArray *counts = [self _sectionCounts];
    Class pathClass = objc_getClass("NSIndexPath");
    if (pathClass == Nil)
        return result;
    for (NSUInteger section = 0; section < counts.count; ++section) {
        NSUInteger count = [counts[section] unsignedIntegerValue];
        for (NSUInteger item = 0; item < count; ++item) {
            NSUInteger indexes[2] = {section, item};
            id path = ((id (*)(id, SEL, const NSUInteger *, NSUInteger))objc_msgSend)(
                (id)pathClass, @selector(indexPathWithIndexes:length:), indexes, 2);
            NSCollectionViewLayoutAttributes *attributes =
                [self layoutAttributesForItemAtIndexPath:path];
            if (attributes != nil && NSIntersectsRect(attributes.frame, rect))
                [result addObject:attributes];
        }
    }
    return result;
}

- (NSSize)collectionViewContentSize
{
    NSRect bounds = _collectionView != nil ? [_collectionView bounds] : NSZeroRect;
    NSArray *counts = [self _sectionCounts];
    NSSize item = [self _effectiveItemSize];
    double extent = 0.0;
    if (_scrollDirection == NSCollectionViewScrollDirectionVertical) {
        for (NSNumber *number in counts) {
            NSUInteger count = number.unsignedIntegerValue;
            double available = bounds.size.width - 2.0 * _sectionInset.width;
            NSUInteger columns = available > 0.0
                ? (NSUInteger)((available + _minimumInteritemSpacing) /
                               (item.width + _minimumInteritemSpacing)) : 1;
            if (columns == 0) columns = 1;
            NSUInteger rows = count / columns + (count % columns != 0);
            extent += 2.0 * _sectionInset.height + _headerReferenceSize.height +
                _footerReferenceSize.height + (double)rows * item.height +
                (rows > 0 ? (double)(rows - 1) * _minimumLineSpacing : 0.0);
        }
        return NSMakeSize(bounds.size.width, extent);
    }
    for (NSNumber *number in counts) {
        NSUInteger count = number.unsignedIntegerValue;
        double available = bounds.size.height - 2.0 * _sectionInset.height;
        NSUInteger rows = available > 0.0
            ? (NSUInteger)((available + _minimumInteritemSpacing) /
                           (item.height + _minimumInteritemSpacing)) : 1;
        if (rows == 0) rows = 1;
        NSUInteger columns = count / rows + (count % rows != 0);
        extent += 2.0 * _sectionInset.width + _headerReferenceSize.width +
            _footerReferenceSize.width + (double)columns * item.width +
            (columns > 0 ? (double)(columns - 1) * _minimumLineSpacing : 0.0);
    }
    return NSMakeSize(extent, bounds.size.height);
}
@end
