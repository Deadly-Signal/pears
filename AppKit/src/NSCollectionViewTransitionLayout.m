// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionViewTransitionLayout.h>
#import <Foundation/NSNumber.h>

@implementation NSCollectionViewTransitionLayout
@synthesize transitionProgress = _transitionProgress;

- (instancetype)init
{
    return [self initWithCurrentLayout:nil nextLayout:nil];
}

- (instancetype)initWithCurrentLayout:(NSCollectionViewLayout *)currentLayout
                           nextLayout:(NSCollectionViewLayout *)nextLayout
{
    self = [super init];
    if (self != nil) {
        _fromLayout = currentLayout;
        _toLayout = nextLayout;
        _transitionProgress = 0.0;
        _accuracy = 0.5;
        _transitionInformationsDict = [[NSMutableDictionary alloc] init];
        _currentLayoutInfos = [[NSMutableDictionary alloc] init];
        _disappearingLayoutAttributes = [[NSMutableArray alloc] init];
        _appearingLayoutAttributes = [[NSMutableArray alloc] init];
    }
    return self;
}
- (NSCollectionViewLayout *)currentLayout { return _fromLayout; }
- (NSCollectionViewLayout *)nextLayout { return _toLayout; }
- (void)setTransitionProgress:(double)value
{
    _transitionProgress = value < 0.0 ? 0.0 : (value > 1.0 ? 1.0 : value);
    _layoutIsValid = 0;
}
- (void)prepareLayout
{
    [super prepareLayout];
    [_fromLayout setCollectionView:_collectionView];
    [_toLayout setCollectionView:_collectionView];
    [_fromLayout prepareLayout];
    [_toLayout prepareLayout];
    _layoutIsValid = 1;
}
- (NSSize)collectionViewContentSize
{
    if (_fromLayout == nil) return _toLayout != nil ? [_toLayout collectionViewContentSize] : NSZeroSize;
    if (_toLayout == nil) return [_fromLayout collectionViewContentSize];
    NSSize from = [_fromLayout collectionViewContentSize];
    NSSize to = [_toLayout collectionViewContentSize];
    return NSMakeSize(from.width + (to.width - from.width) * _transitionProgress,
                      from.height + (to.height - from.height) * _transitionProgress);
}
- (NSCollectionViewLayoutAttributes *)interpolatedLayoutAttributesFromLayoutAttributes:(NSCollectionViewLayoutAttributes *)from
                                                                     toLayoutAttributes:(NSCollectionViewLayoutAttributes *)to
                                                                               progress:(double)progress
{
    if (from == nil) return to != nil ? [to copy] : nil;
    if (to == nil) return [from copy];
    double amount = progress < 0.0 ? 0.0 : (progress > 1.0 ? 1.0 : progress);
    NSCollectionViewLayoutAttributes *result = [from copy];
    NSRect a = from.frame, b = to.frame;
    result.frame = NSMakeRect(a.origin.x + (b.origin.x - a.origin.x) * amount,
                              a.origin.y + (b.origin.y - a.origin.y) * amount,
                              a.size.width + (b.size.width - a.size.width) * amount,
                              a.size.height + (b.size.height - a.size.height) * amount);
    result.hidden = amount >= 1.0 ? to.hidden : from.hidden;
    return result;
}
- (NSCollectionViewLayoutAttributes *)layoutAttributesForItemAtIndexPath:(id)path
{
    NSCollectionViewLayoutAttributes *from = [_fromLayout layoutAttributesForItemAtIndexPath:path];
    NSCollectionViewLayoutAttributes *to = [_toLayout layoutAttributesForItemAtIndexPath:path];
    return [self interpolatedLayoutAttributesFromLayoutAttributes:from toLayoutAttributes:to progress:_transitionProgress];
}
- (NSCollectionViewLayoutAttributes *)layoutAttributesForSupplementaryViewOfKind:(id)kind atIndexPath:(id)path
{
    NSCollectionViewLayoutAttributes *from = [_fromLayout layoutAttributesForSupplementaryViewOfKind:kind atIndexPath:path];
    NSCollectionViewLayoutAttributes *to = [_toLayout layoutAttributesForSupplementaryViewOfKind:kind atIndexPath:path];
    return [self interpolatedLayoutAttributesFromLayoutAttributes:from toLayoutAttributes:to progress:_transitionProgress];
}
- (NSArray *)layoutAttributesForElementsInRect:(NSRect)rect
{
    NSMutableArray *result = [[NSMutableArray alloc] init];
    NSArray *from = [_fromLayout layoutAttributesForElementsInRect:rect] ?: @[];
    NSArray *to = [_toLayout layoutAttributesForElementsInRect:rect] ?: @[];
    for (NSCollectionViewLayoutAttributes *attributes in from) {
        NSCollectionViewLayoutAttributes *other = nil;
        for (NSCollectionViewLayoutAttributes *candidate in to)
            if ([candidate.indexPath isEqual:attributes.indexPath] &&
                ((candidate.representedElementKind == attributes.representedElementKind) ||
                 [candidate.representedElementKind isEqual:attributes.representedElementKind])) {
                other = candidate; break;
            }
        NSCollectionViewLayoutAttributes *mixed =
            [self interpolatedLayoutAttributesFromLayoutAttributes:attributes toLayoutAttributes:other progress:_transitionProgress];
        if (mixed != nil && NSIntersectsRect(mixed.frame, rect)) [result addObject:mixed];
    }
    for (NSCollectionViewLayoutAttributes *attributes in to) {
        BOOL found = NO;
        for (NSCollectionViewLayoutAttributes *candidate in from)
            if ([candidate.indexPath isEqual:attributes.indexPath]) { found = YES; break; }
        if (!found && _transitionProgress > 0.0 && NSIntersectsRect(attributes.frame, rect))
            [result addObject:[attributes copy]];
    }
    return result;
}
- (void)updateValue:(double)value forAnimatedKey:(id)key
{
    if (key != nil) _transitionInformationsDict[key] = @(value);
}
- (double)valueForAnimatedKey:(id)key
{
    return key != nil ? [_transitionInformationsDict[key] doubleValue] : 0.0;
}
- (void)invalidateLayout
{
    [super invalidateLayout];
    [_fromLayout invalidateLayout];
    [_toLayout invalidateLayout];
    _layoutIsValid = 0;
}
@end
