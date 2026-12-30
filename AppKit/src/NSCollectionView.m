// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionView.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

@protocol PearsCollectionIndexPath
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
@end

@interface PearsCollectionViewState : NSObject {
@public
    __weak id<NSCollectionViewDataSource> dataSource;
    NSCollectionViewLayout *layout;
    NSMutableArray<NSNumber *> *sectionCounts;
    NSInteger totalItems;
}
@end
@implementation PearsCollectionViewState
@end

static char PearsCollectionViewStateKey;

static PearsCollectionViewState *PearsCollectionState(NSCollectionView *view,
                                                       BOOL create)
{
    PearsCollectionViewState *state =
        objc_getAssociatedObject(view, &PearsCollectionViewStateKey);
    if (state == nil && create) {
        state = [[PearsCollectionViewState alloc] init];
        state->sectionCounts = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(view, &PearsCollectionViewStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSCollectionView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _cvFlags.selectable = 1;
        _cvFlags.avoidsEmptySelection = 0;
        _selectionIndexes = [[NSMutableIndexSet alloc] init];
        (void)PearsCollectionState(self, YES);
    }
    return self;
}

- (void)setDataSource:(id<NSCollectionViewDataSource>)source
{
    PearsCollectionState(self, YES)->dataSource = source;
    [self reloadData];
}

- (id<NSCollectionViewDataSource>)dataSource
{
    return PearsCollectionState(self, YES)->dataSource;
}

- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (NSArray *)content { return _content; }
- (void)setContent:(NSArray *)value
{
    _content = [value copy];
    [self reloadData];
}

- (NSCollectionViewLayout *)collectionViewLayout
{
    return PearsCollectionState(self, YES)->layout;
}

- (void)setCollectionViewLayout:(NSCollectionViewLayout *)value
{
    PearsCollectionState(self, YES)->layout = value;
}

- (NSInteger)numberOfSections
{
    return (NSInteger)PearsCollectionState(self, YES)->sectionCounts.count;
}

- (BOOL)isSelectable { return _cvFlags.selectable != 0; }
- (void)setSelectable:(signed char)value
{
    _cvFlags.selectable = value != 0;
    if (value == 0)
        [self deselectAll:nil];
}

- (BOOL)allowsMultipleSelection { return _cvFlags.allowsMultipleSelection != 0; }
- (void)setAllowsMultipleSelection:(signed char)value
{
    _cvFlags.allowsMultipleSelection = value != 0;
    if (value == 0 && _selectionIndexes.count > 1) {
        NSUInteger first = _selectionIndexes.firstIndex;
        [_selectionIndexes removeAllIndexes];
        if (first != NSNotFound)
            [_selectionIndexes addIndex:first];
    }
}

- (BOOL)allowsEmptySelection { return _cvFlags.avoidsEmptySelection == 0; }
- (void)setAllowsEmptySelection:(signed char)value
{
    _cvFlags.avoidsEmptySelection = value == 0;
}

- (NSIndexSet *)selectionIndexes { return [_selectionIndexes copy]; }
- (void)setSelectionIndexes:(NSIndexSet *)indexes
{
    [_selectionIndexes removeAllIndexes];
    if (!_cvFlags.selectable)
        return;

    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    NSUInteger index = indexes.firstIndex;
    while (index != NSNotFound && index < (NSUInteger)state->totalItems) {
        [_selectionIndexes addIndex:index];
        if (!_cvFlags.allowsMultipleSelection)
            break;
        index = [indexes indexGreaterThanIndex:index];
    }
}

- (void)reloadData
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    [state->sectionCounts removeAllObjects];
    state->totalItems = 0;
    NSInteger sectionCount = state->dataSource != nil
        ? [state->dataSource numberOfSectionsInCollectionView:self]
        : (_content != nil ? 1 : 0);
    if (sectionCount < 0)
        sectionCount = 0;

    for (NSInteger section = 0; section < sectionCount; ++section) {
        NSInteger count = state->dataSource != nil
            ? [state->dataSource collectionView:self numberOfItemsInSection:section]
            : (NSInteger)_content.count;
        if (count < 0)
            count = 0;
        [state->sectionCounts addObject:@(count)];
        state->totalItems += count;
    }
    [self setSelectionIndexes:_selectionIndexes];
}

- (NSInteger)numberOfItemsInSection:(NSInteger)section
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (section < 0 || (NSUInteger)section >= state->sectionCounts.count)
        return 0;
    return state->sectionCounts[(NSUInteger)section].integerValue;
}

- (void)selectItemsAtIndexPaths:(id)paths scrollPosition:(NSUInteger)position
{
    (void)position;
    if (!_cvFlags.selectable)
        return;
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    for (id<PearsCollectionIndexPath> path in paths) {
        NSInteger section = path.length > 1
            ? (NSInteger)[path indexAtPosition:0] : 0;
        NSInteger item = path.length > 1
            ? (NSInteger)[path indexAtPosition:1]
            : (NSInteger)[path indexAtPosition:0];
        if (section < 0 || (NSUInteger)section >= state->sectionCounts.count)
            continue;
        NSInteger count = state->sectionCounts[(NSUInteger)section].integerValue;
        if (item < 0 || item >= count)
            continue;
        NSUInteger flat = (NSUInteger)item;
        for (NSInteger prior = 0; prior < section; ++prior)
            flat += (NSUInteger)state->sectionCounts[(NSUInteger)prior].unsignedIntegerValue;
        if (!_cvFlags.allowsMultipleSelection)
            [_selectionIndexes removeAllIndexes];
        [_selectionIndexes addIndex:flat];
    }
}

- (void)deselectAll:(id)sender
{
    (void)sender;
    if (_cvFlags.avoidsEmptySelection == 0)
        [_selectionIndexes removeAllIndexes];
}

- (id)itemAtIndexPath:(id)path
{
    if (_content == nil || path == nil)
        return nil;
    id<PearsCollectionIndexPath> indexPath = path;
    NSInteger item = indexPath.length > 1
        ? (NSInteger)[indexPath indexAtPosition:1]
        : (NSInteger)[indexPath indexAtPosition:0];
    return item >= 0 && item < (NSInteger)_content.count
        ? _content[(NSUInteger)item] : nil;
}

- (void)layout
{
    // TODO: Layout attributes, virtualization, reuse, and drawing are not implemented.
}

@end
