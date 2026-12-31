// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionView.h>
#import <AppKit/NSAnimation.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSNull.h>
#import <Foundation/NSMutableDictionary.h>
#include <math.h>
#import <objc/message.h>
#import <objc/runtime.h>

@interface NSObject (PearsCollectionLayoutGeometry)
- (NSRect)frame;
- (NSRect)bounds;
- (id)layoutAttributesForItemAtIndexPath:(id)indexPath;
- (id)view;
@end

@protocol PearsCollectionIndexPath
- (NSUInteger)length;
- (NSUInteger)indexAtPosition:(NSUInteger)position;
@end

@interface PearsCollectionViewState : NSObject {
@public
    __weak id<NSCollectionViewDataSource> dataSource;
    NSCollectionViewLayout *layout;
    NSMutableArray<NSNumber *> *sectionCounts;
    NSMutableDictionary *registeredItemClasses;
    NSMutableDictionary *reuseQueues;
    NSMutableDictionary *registeredSupplementaryClasses;
    NSMutableDictionary *supplementaryReuseQueues;
    NSUInteger totalItems;
    NSMutableDictionary *displayedByPath;
    NSMutableDictionary *displayedSupplementaryByKey;
    BOOL layoutInvalid;
    BOOL layingOut;
    BOOL retainRemovedItemsForAnimation;
}
@end
@implementation PearsCollectionViewState
@end

static char PearsCollectionViewStateKey;

static NSString *PearsSupplementaryRegistrationKey(id kind, id identifier)
{
    if (![kind isKindOfClass:[NSString class]] ||
        ![identifier isKindOfClass:[NSString class]])
        return nil;
    return [NSString stringWithFormat:@"%@\x1f%@", kind, identifier];
}

static PearsCollectionViewState *PearsCollectionState(NSCollectionView *view,
                                                       BOOL create)
{
    PearsCollectionViewState *state =
        objc_getAssociatedObject(view, &PearsCollectionViewStateKey);
    if (state == nil && create) {
        state = [[PearsCollectionViewState alloc] init];
        state->sectionCounts = [[NSMutableArray alloc] init];
        state->registeredItemClasses = [[NSMutableDictionary alloc] init];
        state->reuseQueues = [[NSMutableDictionary alloc] init];
        state->registeredSupplementaryClasses = [[NSMutableDictionary alloc] init];
        state->supplementaryReuseQueues = [[NSMutableDictionary alloc] init];
        state->displayedByPath = [[NSMutableDictionary alloc] init];
        state->displayedSupplementaryByKey = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(view, &PearsCollectionViewStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static BOOL PearsCollectionReadIndexPath(id path, NSUInteger *section,
                                         NSUInteger *item)
{
    if (path == nil || ![path respondsToSelector:@selector(length)] ||
        ![path respondsToSelector:@selector(indexAtPosition:)])
        return NO;

    id<PearsCollectionIndexPath> indexPath = path;
    NSUInteger length = indexPath.length;
    if (length == 1) {
        *section = 0;
        *item = [indexPath indexAtPosition:0];
        return *item != NSNotFound;
    }
    if (length != 2)
        return NO;
    *section = [indexPath indexAtPosition:0];
    *item = [indexPath indexAtPosition:1];
    return *section != NSNotFound && *item != NSNotFound;
}

static BOOL PearsCollectionFlatIndexForPath(NSCollectionView *view, id path,
                                            NSUInteger *flatIndex)
{
    NSUInteger section = 0;
    NSUInteger item = 0;
    if (!PearsCollectionReadIndexPath(path, &section, &item))
        return NO;

    PearsCollectionViewState *state = PearsCollectionState(view, YES);
    if (section >= state->sectionCounts.count)
        return NO;
    NSUInteger flat = 0;
    for (NSUInteger prior = 0; prior < section; ++prior) {
        NSUInteger count = state->sectionCounts[prior].unsignedIntegerValue;
        if (count > NSUIntegerMax - flat)
            return NO;
        flat += count;
    }
    NSUInteger count = state->sectionCounts[section].unsignedIntegerValue;
    if (item >= count || item > NSUIntegerMax - flat)
        return NO;
    *flatIndex = flat + item;
    return YES;
}

static id PearsCollectionCreateIndexPath(NSUInteger section, NSUInteger item)
{
    Class indexPathClass = objc_getClass("NSIndexPath");
    if (indexPathClass == Nil)
        return nil;
    NSUInteger indexes[2] = {section, item};
    SEL selector = sel_registerName("indexPathWithIndexes:length:");
    id (*send)(id, SEL, const NSUInteger *, NSUInteger) =
        (id (*)(id, SEL, const NSUInteger *, NSUInteger))objc_msgSend;
    return send((id)indexPathClass, selector, indexes, 2);
}

static BOOL PearsCollectionPathForFlatIndex(NSCollectionView *view,
                                            NSUInteger flatIndex,
                                            NSUInteger *section,
                                            NSUInteger *item)
{
    PearsCollectionViewState *state = PearsCollectionState(view, YES);
    if (flatIndex >= state->totalItems)
        return NO;
    NSUInteger remaining = flatIndex;
    for (NSUInteger current = 0; current < state->sectionCounts.count; ++current) {
        NSUInteger count = state->sectionCounts[current].unsignedIntegerValue;
        if (remaining < count) {
            *section = current;
            *item = remaining;
            return YES;
        }
        remaining -= count;
    }
    return NO;
}

// Keep count snapshots representable by Foundation collections and by the
// NSInteger-returning public count API.
static NSUInteger PearsCollectionBoundedCount(NSInteger count)
{
    return count <= 0 ? 0 : (NSUInteger)count;
}

static void PearsCollectionNormalizeSelection(NSMutableIndexSet *selection,
                                             NSUInteger totalItems,
                                             BOOL selectable,
                                             BOOL allowsMultipleSelection,
                                             BOOL avoidsEmptySelection)
{
    if (selection == nil)
        return;
    if (!selectable) {
        [selection removeAllIndexes];
        return;
    }

    NSMutableIndexSet *valid = [[NSMutableIndexSet alloc] init];
    NSUInteger index = selection.firstIndex;
    while (index != NSNotFound && index < totalItems) {
        [valid addIndex:index];
        if (!allowsMultipleSelection)
            break;
        index = [selection indexGreaterThanIndex:index];
    }
    [selection removeAllIndexes];
    [selection addIndexes:valid];
    if (avoidsEmptySelection && selection.count == 0 && totalItems > 0)
        [selection addIndex:0];
}

static void PearsCollectionNotifySelectionChange(NSCollectionView *view,
                                                 NSIndexSet *oldIndexes,
                                                 NSIndexSet *newIndexes)
{
    if ([oldIndexes isEqual:newIndexes])
        return;

    id delegate = [view delegate];
    NSMutableArray *deselectedPaths = [[NSMutableArray alloc] init];
    NSMutableArray *selectedPaths = [[NSMutableArray alloc] init];

    // Build each callback payload before notifying. In particular, selection
    // replacement should produce one delegate call per changed set, not one
    // call per item in that set.
    NSUInteger index = [oldIndexes firstIndex];
    while (index != NSNotFound) {
        if (![newIndexes containsIndex:index]) {
            NSUInteger section = 0;
            NSUInteger item = 0;
            if (PearsCollectionPathForFlatIndex(view, index, &section, &item)) {
                id path = PearsCollectionCreateIndexPath(section, item);
                if (path != nil)
                    [deselectedPaths addObject:path];
            }
        }
        index = [oldIndexes indexGreaterThanIndex:index];
    }

    index = [newIndexes firstIndex];
    while (index != NSNotFound) {
        if (![oldIndexes containsIndex:index]) {
            NSUInteger section = 0;
            NSUInteger item = 0;
            if (PearsCollectionPathForFlatIndex(view, index, &section, &item)) {
                id path = PearsCollectionCreateIndexPath(section, item);
                if (path != nil)
                    [selectedPaths addObject:path];
            }
        }
        index = [newIndexes indexGreaterThanIndex:index];
    }

    SEL selector = sel_registerName(
        "collectionView:didDeselectItemsAtIndexPaths:");
    if (deselectedPaths.count != 0 && [delegate respondsToSelector:selector]) {
        NSSet *paths = [[NSSet alloc] initWithArray:deselectedPaths];
        void (*send)(id, SEL, id, id) =
            (void (*)(id, SEL, id, id))objc_msgSend;
        send(delegate, selector, view, paths);
    }
    selector = sel_registerName("collectionView:didSelectItemsAtIndexPaths:");
    if (selectedPaths.count != 0 && [delegate respondsToSelector:selector]) {
        NSSet *paths = [[NSSet alloc] initWithArray:selectedPaths];
        void (*send)(id, SEL, id, id) =
            (void (*)(id, SEL, id, id))objc_msgSend;
        send(delegate, selector, view, paths);
    }
    PearsCollectionViewState *state = PearsCollectionState(view, NO);
    if (state != nil) {
        NSMutableArray *changedPaths = [deselectedPaths mutableCopy];
        [changedPaths addObjectsFromArray:selectedPaths];
        for (id path in changedPaths) {
            id item = state->displayedByPath[path];
            id itemView = [item respondsToSelector:@selector(view)] ? [item view] : item;
            SEL highlight = sel_registerName("setHighlightState:");
            NSInteger selected = 0;
            NSUInteger section = 0, itemIndex = 0, flat = 0;
            if (PearsCollectionReadIndexPath(path, &section, &itemIndex) &&
                PearsCollectionFlatIndexForPath(view, path, &flat))
                selected = [newIndexes containsIndex:flat] ? 1 : 0;
            if ([itemView respondsToSelector:highlight]) {
                void (*sendHighlight)(id, SEL, NSInteger) =
                    (void (*)(id, SEL, NSInteger))objc_msgSend;
                sendHighlight(itemView, highlight, selected);
            }
            if ([item respondsToSelector:highlight]) {
                void (*sendHighlight)(id, SEL, NSInteger) =
                    (void (*)(id, SEL, NSInteger))objc_msgSend;
                sendHighlight(item, highlight, selected);
            }
        }
    }
    SEL action = sel_registerName("collectionView:didChangeSelection:");
    if (selectedPaths.count != 0 && [view respondsToSelector:action]) {
        void (*sendAction)(id, SEL, id, id) =
            (void (*)(id, SEL, id, id))objc_msgSend;
        sendAction(view, action, view, [[NSSet alloc] initWithArray:selectedPaths]);
    }
}

static void PearsCollectionInvalidateLayout(NSCollectionView *view,
                                            PearsCollectionViewState *state)
{
    state->layoutInvalid = YES;
    if (state->layout != nil &&
        [(id)state->layout respondsToSelector:sel_registerName("invalidateLayout")]) {
        void (*invalidate)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
        invalidate(state->layout, sel_registerName("invalidateLayout"));
    }
    [view setNeedsLayout:YES];
}

static BOOL PearsCollectionDictionaryContainsIdenticalValue(NSDictionary *dictionary,
                                                            id value)
{
    for (id candidate in dictionary.allValues) {
        if (candidate == value)
            return YES;
    }
    return NO;
}

static void PearsCollectionMoveSelection(NSCollectionView *view,
                                         NSInteger horizontal,
                                         NSInteger vertical)
{
    PearsCollectionViewState *state = PearsCollectionState(view, YES);
    NSIndexSet *selection = [view selectionIndexes];
    NSUInteger current = selection.firstIndex;
    if (state->totalItems == 0)
        return;
    if (current == NSNotFound) {
        current = 0;
    } else {
        NSRect origin = [view frameForItemAtIndex:current];
        double originX = NSMidX(origin);
        double originY = NSMidY(origin);
        double bestPrimary = HUGE_VAL;
        double bestSecondary = HUGE_VAL;
        NSUInteger best = NSNotFound;
        for (NSUInteger candidate = 0; candidate < state->totalItems; ++candidate) {
            if (candidate == current)
                continue;
            NSRect frame = [view frameForItemAtIndex:candidate];
            double dx = NSMidX(frame) - originX;
            double dy = NSMidY(frame) - originY;
            double primary = horizontal != 0 ? dx * horizontal : dy * vertical;
            double secondary = horizontal != 0 ? fabs(dy) : fabs(dx);
            if (primary <= 0.0)
                continue;
            if (primary < bestPrimary ||
                (primary == bestPrimary && secondary < bestSecondary)) {
                bestPrimary = primary;
                bestSecondary = secondary;
                best = candidate;
            }
        }
        if (best != NSNotFound)
            current = best;
    }
    NSUInteger section = 0, item = 0;
    if (PearsCollectionPathForFlatIndex(view, current, &section, &item))
        [view selectItemAtIndexPath:PearsCollectionCreateIndexPath(section, item)
                     scrollPosition:1];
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
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (state->layout == value)
        return;
    if (state->layout != nil &&
        [(id)state->layout respondsToSelector:sel_registerName("setCollectionView:")]) {
        ((void (*)(id, SEL, id))objc_msgSend)(
            state->layout, sel_registerName("setCollectionView:"), nil);
    }
    state->layout = value;
    if (value != nil &&
        [(id)value respondsToSelector:sel_registerName("setCollectionView:")]) {
        ((void (*)(id, SEL, id))objc_msgSend)(
            value, sel_registerName("setCollectionView:"), self);
    }
    PearsCollectionInvalidateLayout(self, state);
}

- (NSArray *)backgroundColors
{
    return _backgroundColors;
}

- (void)setBackgroundColors:(NSArray *)colors
{
    NSArray *normalizedColors = colors;
    if (normalizedColors == nil) {
        Class colorClass = objc_getClass("NSColor");
        SEL clearColorSelector = sel_registerName("clearColor");
        if (colorClass != Nil && [colorClass respondsToSelector:clearColorSelector]) {
            id (*sendColor)(id, SEL) = (id (*)(id, SEL))objc_msgSend;
            id clearColor = sendColor((id)colorClass, clearColorSelector);
            normalizedColors = clearColor != nil ? @[clearColor] : nil;
        }
    }
    if ((_backgroundColors == normalizedColors) ||
        [_backgroundColors isEqual:normalizedColors])
        return;

    _backgroundColors = [normalizedColors copy];
    // Tahoe refreshes the enclosing clip view when the collection's
    // background palette changes; keep the redraw scoped to that viewport.
    id parent = [self superview];
    Class clipViewClass = objc_getClass("NSClipView");
    if (clipViewClass != Nil && [parent isKindOfClass:clipViewClass] &&
        [parent respondsToSelector:@selector(setNeedsDisplay:)]) {
        void (*send)(id, SEL, BOOL) = (void (*)(id, SEL, BOOL))objc_msgSend;
        send(parent, @selector(setNeedsDisplay:), YES);
    }
}

- (NSInteger)numberOfSections
{
    NSUInteger count = PearsCollectionState(self, YES)->sectionCounts.count;
    return count > (NSUInteger)NSIntegerMax ? NSIntegerMax : (NSInteger)count;
}

- (BOOL)isSelectable { return _cvFlags.selectable != 0; }
- (void)setSelectable:(signed char)value
{
    _cvFlags.selectable = value != 0;
    if (value == 0)
        [_selectionIndexes removeAllIndexes];
    else
        PearsCollectionNormalizeSelection(
            _selectionIndexes, PearsCollectionState(self, YES)->totalItems,
            _cvFlags.selectable, _cvFlags.allowsMultipleSelection,
            _cvFlags.avoidsEmptySelection);
}

- (BOOL)allowsMultipleSelection { return _cvFlags.allowsMultipleSelection != 0; }
- (void)setAllowsMultipleSelection:(signed char)value
{
    _cvFlags.allowsMultipleSelection = value != 0;
    PearsCollectionNormalizeSelection(
        _selectionIndexes, PearsCollectionState(self, YES)->totalItems,
        _cvFlags.selectable, _cvFlags.allowsMultipleSelection,
        _cvFlags.avoidsEmptySelection);
}

- (BOOL)allowsEmptySelection { return _cvFlags.avoidsEmptySelection == 0; }
- (void)setAllowsEmptySelection:(signed char)value
{
    _cvFlags.avoidsEmptySelection = value == 0;
    PearsCollectionNormalizeSelection(
        _selectionIndexes, PearsCollectionState(self, YES)->totalItems,
        _cvFlags.selectable, _cvFlags.allowsMultipleSelection,
        _cvFlags.avoidsEmptySelection);
}

- (NSIndexSet *)selectionIndexes { return [_selectionIndexes copy]; }
- (void)setSelectionIndexes:(NSIndexSet *)indexes
{
    NSIndexSet *oldIndexes = [_selectionIndexes copy];
    [_selectionIndexes removeAllIndexes];
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    NSUInteger index = indexes != nil ? indexes.firstIndex : NSNotFound;
    while (index != NSNotFound && index < (NSUInteger)state->totalItems) {
        [_selectionIndexes addIndex:index];
        if (!_cvFlags.allowsMultipleSelection)
            break;
        index = [indexes indexGreaterThanIndex:index];
    }
    PearsCollectionNormalizeSelection(
        _selectionIndexes, state->totalItems, _cvFlags.selectable,
        _cvFlags.allowsMultipleSelection, _cvFlags.avoidsEmptySelection);
    PearsCollectionNotifySelectionChange(self, oldIndexes, _selectionIndexes);
}

- (NSSet *)selectionIndexPaths
{
    NSMutableArray *paths = [[NSMutableArray alloc] init];
    NSUInteger index = _selectionIndexes.firstIndex;
    while (index != NSNotFound) {
        NSUInteger section = 0;
        NSUInteger item = 0;
        if (PearsCollectionPathForFlatIndex(self, index, &section, &item)) {
            id path = PearsCollectionCreateIndexPath(section, item);
            if (path != nil)
                [paths addObject:path];
        }
        index = [_selectionIndexes indexGreaterThanIndex:index];
    }
    return [[NSSet alloc] initWithArray:paths];
}

- (void)setSelectionIndexPaths:(NSSet *)paths
{
    NSIndexSet *oldIndexes = [_selectionIndexes copy];
    [_selectionIndexes removeAllIndexes];
    if (_cvFlags.selectable) {
        for (id path in paths) {
            NSUInteger flatIndex = 0;
            if (!PearsCollectionFlatIndexForPath(self, path, &flatIndex))
                continue;
            [_selectionIndexes addIndex:flatIndex];
        }
    }
    PearsCollectionNormalizeSelection(
        _selectionIndexes, PearsCollectionState(self, YES)->totalItems,
        _cvFlags.selectable, _cvFlags.allowsMultipleSelection,
        _cvFlags.avoidsEmptySelection);
    PearsCollectionNotifySelectionChange(self, oldIndexes, _selectionIndexes);
}

- (void)reloadData
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    NSIndexSet *oldSelection = [_selectionIndexes copy];
    // An explicit reload invalidates visible and queued objects from the
    // previous data-source snapshot.
    [state->reuseQueues removeAllObjects];
    [state->supplementaryReuseQueues removeAllObjects];
    for (id pathKey in state->displayedByPath.allKeys) {
        id item = state->displayedByPath[pathKey];
        [item removeFromSuperview];
    }
    [state->displayedByPath removeAllObjects];
    for (id view in state->displayedSupplementaryByKey.allValues)
        [view removeFromSuperview];
    [state->displayedSupplementaryByKey removeAllObjects];
    PearsCollectionInvalidateLayout(self, state);
    [_displayedItems removeAllObjects];
    // Selection is stored as a flattened index set. Preserve its index-path
    // meaning across count changes by snapshotting paths against old counts.
    NSMutableArray *selectedPaths = [[NSMutableArray alloc] init];
    NSUInteger selected = _selectionIndexes.firstIndex;
    while (selected != NSNotFound) {
        NSUInteger section = 0;
        NSUInteger item = 0;
        if (PearsCollectionPathForFlatIndex(self, selected, &section, &item)) {
            id path = PearsCollectionCreateIndexPath(section, item);
            if (path != nil)
                [selectedPaths addObject:path];
        }
        selected = [_selectionIndexes indexGreaterThanIndex:selected];
    }
    [state->sectionCounts removeAllObjects];
    state->totalItems = 0;
    NSInteger sectionCount = state->dataSource != nil
        ? ([state->dataSource respondsToSelector:
                @selector(numberOfSectionsInCollectionView:)]
            ? [state->dataSource numberOfSectionsInCollectionView:self] : 1)
        : (_content != nil ? 1 : 0);
    if (sectionCount < 0)
        sectionCount = 0;

    // Publish section counts as a single rebuilt snapshot. A malformed data
    // source can return negative counts; treat these like empty sections and
    // saturate the aggregate instead of allowing wraparound.
    for (NSInteger section = 0; section < sectionCount; ++section) {
        NSInteger count = state->dataSource != nil
            ? [state->dataSource collectionView:self numberOfItemsInSection:section]
            : (NSInteger)_content.count;
        NSUInteger unsignedCount = PearsCollectionBoundedCount(count);
        [state->sectionCounts addObject:@(unsignedCount)];
        state->totalItems = unsignedCount > NSUIntegerMax - state->totalItems
            ? NSUIntegerMax : state->totalItems + unsignedCount;
    }
    [_selectionIndexes removeAllIndexes];
    for (id path in selectedPaths) {
        NSUInteger flat = 0;
        if (PearsCollectionFlatIndexForPath(self, path, &flat))
            [_selectionIndexes addIndex:flat];
    }
    PearsCollectionNormalizeSelection(
        _selectionIndexes, state->totalItems,
        _cvFlags.selectable, _cvFlags.allowsMultipleSelection,
        _cvFlags.avoidsEmptySelection);
    PearsCollectionNotifySelectionChange(self, oldSelection, _selectionIndexes);
    [self setNeedsLayout:YES];
}

- (NSInteger)numberOfItemsInSection:(NSInteger)section
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (section < 0 || (NSUInteger)section >= state->sectionCounts.count)
        return 0;
    NSUInteger count = state->sectionCounts[(NSUInteger)section].unsignedIntegerValue;
    return count > (NSUInteger)NSIntegerMax ? NSIntegerMax : (NSInteger)count;
}

- (id)itemAtIndex:(NSUInteger)index
{
    NSUInteger section = 0, item = 0;
    if (!PearsCollectionPathForFlatIndex(self, index, &section, &item))
        return nil;
    return [self itemAtIndexPath:PearsCollectionCreateIndexPath(section, item)];
}

- (id)indexPathForItemAtPoint:(NSPoint)point
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    for (NSUInteger flat = 0; flat < state->totalItems; ++flat) {
        if (!NSPointInRect(point, [self frameForItemAtIndex:flat]))
            continue;
        NSUInteger section = 0, item = 0;
        if (PearsCollectionPathForFlatIndex(self, flat, &section, &item))
            return PearsCollectionCreateIndexPath(section, item);
        return nil;
    }
    return nil;
}

- (id)indexPathForItem:(id)item
{
    if (item == nil)
        return nil;
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    for (id path in state->displayedByPath) {
        if (state->displayedByPath[path] == item)
            return path;
    }
    return nil;
}

- (NSSet *)indexPathsForVisibleItems
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    NSMutableSet *paths = [[NSMutableSet alloc] init];
    NSRect visible = [self bounds];
    id clip = [self superview];
    SEL visibleRect = sel_registerName("documentVisibleRect");
    if ([clip respondsToSelector:visibleRect])
        visible = ((NSRect (*)(id, SEL))objc_msgSend)(clip, visibleRect);
    for (NSUInteger flat = 0; flat < state->totalItems; ++flat) {
        if (!NSIntersectsRect([self frameForItemAtIndex:flat], visible))
            continue;
        NSUInteger section = 0, item = 0;
        if (PearsCollectionPathForFlatIndex(self, flat, &section, &item)) {
            id path = PearsCollectionCreateIndexPath(section, item);
            if (path != nil)
                [paths addObject:path];
        }
    }
    return paths;
}

- (NSArray *)visibleItems
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    NSMutableArray *items = [[NSMutableArray alloc] init];
    for (id path in [self indexPathsForVisibleItems]) {
        id item = state->displayedByPath[path];
        if (item != nil)
            [items addObject:item];
    }
    return items;
}

- (void)scrollToItemAtIndexPath:(id)path scrollPosition:(NSUInteger)position
{
    NSUInteger flat = 0;
    if (!PearsCollectionFlatIndexForPath(self, path, &flat))
        return;
    NSRect target = [self frameForItemAtIndex:flat];
    id clip = [self superview];
    SEL scrollSelector = sel_registerName("scrollToPoint:");
    if (!NSIsEmptyRect(target) && [clip respondsToSelector:scrollSelector]) {
        NSPoint point = target.origin;
        if (position == 2)
            point.y += target.size.height;
        ((void (*)(id, SEL, NSPoint))objc_msgSend)(clip, scrollSelector, point);
    }
}

- (void)scrollToItemsAtIndexPaths:(id)paths scrollPosition:(NSUInteger)position
{
    id path = [paths respondsToSelector:@selector(anyObject)] ? [paths anyObject] : nil;
    [self scrollToItemAtIndexPath:path scrollPosition:position];
}

- (void)selectItemAtIndexPath:(id)indexPath scrollPosition:(NSUInteger)position
{
    if (indexPath == nil)
        return;
    [self selectItemsAtIndexPaths:@[indexPath] scrollPosition:position];
}

- (void)selectItemsAtIndexPaths:(id)paths scrollPosition:(NSUInteger)position
{
    if (!_cvFlags.selectable)
        return;
    NSMutableArray *requested = [[NSMutableArray alloc] init];
    for (id path in paths) {
        NSUInteger flat = 0;
        if (PearsCollectionFlatIndexForPath(self, path, &flat))
            [requested addObject:path];
    }
    id delegate = [self delegate];
    SEL shouldSelect = sel_registerName(
        "collectionView:shouldSelectItemsAtIndexPaths:");
    if (requested.count != 0 && [delegate respondsToSelector:shouldSelect]) {
        NSSet *candidatePaths = [[NSSet alloc] initWithArray:requested];
        BOOL (*send)(id, SEL, id, id) = (BOOL (*)(id, SEL, id, id))objc_msgSend;
        if (!send(delegate, shouldSelect, self, candidatePaths))
            return;
    }
    NSIndexSet *oldIndexes = [_selectionIndexes copy];
    BOOL selectedItem = NO;
    for (id<PearsCollectionIndexPath> path in requested) {
        if (!_cvFlags.allowsMultipleSelection && selectedItem)
            break;
        NSUInteger flat = 0;
        if (!PearsCollectionFlatIndexForPath(self, path, &flat))
            continue;
        if (!_cvFlags.allowsMultipleSelection)
            [_selectionIndexes removeAllIndexes];
        [_selectionIndexes addIndex:flat];
        selectedItem = YES;
    }
    PearsCollectionNotifySelectionChange(self, oldIndexes, _selectionIndexes);
    // Scroll after selection so layout has a chance to materialize the target.
    if (position != 0 && requested.count != 0) {
        NSUInteger flat = 0;
        if (PearsCollectionFlatIndexForPath(self, requested.firstObject, &flat)) {
            NSRect target = [self frameForItemAtIndex:flat];
            id clip = [self superview];
            SEL scrollSelector = sel_registerName("scrollToPoint:");
            if ((target.size.width > 0.0 || target.size.height > 0.0) &&
                [clip respondsToSelector:scrollSelector]) {
                NSPoint point = target.origin;
                if (position == 2)
                    point.y += target.size.height;
                void (*scroll)(id, SEL, NSPoint) =
                    (void (*)(id, SEL, NSPoint))objc_msgSend;
                scroll(clip, scrollSelector, point);
            }
        }
    }
}

- (void)deselectItemAtIndexPath:(id)indexPath
{
    NSIndexSet *oldIndexes = [_selectionIndexes copy];
    NSUInteger flat = 0;
    id delegate = [self delegate];
    SEL shouldDeselect = sel_registerName(
        "collectionView:shouldDeselectItemsAtIndexPaths:");
    if (PearsCollectionFlatIndexForPath(self, indexPath, &flat) &&
        [delegate respondsToSelector:shouldDeselect]) {
        BOOL (*send)(id, SEL, id, id) = (BOOL (*)(id, SEL, id, id))objc_msgSend;
        if (!send(delegate, shouldDeselect, self,
                  [[NSSet alloc] initWithObjects:indexPath, nil]))
            return;
    }
    if (PearsCollectionFlatIndexForPath(self, indexPath, &flat))
        [_selectionIndexes removeIndex:flat];
    PearsCollectionNormalizeSelection(
        _selectionIndexes, PearsCollectionState(self, YES)->totalItems,
        _cvFlags.selectable, _cvFlags.allowsMultipleSelection,
        _cvFlags.avoidsEmptySelection);
    PearsCollectionNotifySelectionChange(self, oldIndexes, _selectionIndexes);
}

- (void)deselectItemsAtIndexPaths:(id)indexPaths
{
    NSIndexSet *oldIndexes = [_selectionIndexes copy];
    for (id path in indexPaths) {
        NSUInteger flat = 0;
        if (PearsCollectionFlatIndexForPath(self, path, &flat))
            [_selectionIndexes removeIndex:flat];
    }
    PearsCollectionNormalizeSelection(
        _selectionIndexes, PearsCollectionState(self, YES)->totalItems,
        _cvFlags.selectable, _cvFlags.allowsMultipleSelection,
        _cvFlags.avoidsEmptySelection);
    PearsCollectionNotifySelectionChange(self, oldIndexes, _selectionIndexes);
}

- (void)deselectAll:(id)sender
{
    (void)sender;
    NSIndexSet *oldIndexes = [_selectionIndexes copy];
    if (_cvFlags.avoidsEmptySelection == 0) {
        [_selectionIndexes removeAllIndexes];
        PearsCollectionNotifySelectionChange(self, oldIndexes, _selectionIndexes);
    }
}

- (id)itemAtIndexPath:(id)path
{
    NSUInteger section = 0;
    NSUInteger item = 0;
    if (!PearsCollectionReadIndexPath(path, &section, &item))
        return nil;
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (section >= state->sectionCounts.count ||
        item >= state->sectionCounts[section].unsignedIntegerValue)
        return nil;
    if (state->dataSource != nil &&
        [state->dataSource respondsToSelector:
            @selector(collectionView:itemForRepresentedObjectAtIndexPath:)]) {
        // Validate against the last reload snapshot before calling user code:
        // data sources must never receive an out-of-range path through this API.
        return [state->dataSource collectionView:self
            itemForRepresentedObjectAtIndexPath:path];
    }
    if (section != 0 || _content == nil || item >= _content.count)
        return nil;
    return _content[item];
}

- (void)selectItemAtIndexPath:(id)path
{
    [self selectItemAtIndexPath:path scrollPosition:0];
}

- (id)layoutAttributesForItemAtIndexPath:(id)path
{
    NSUInteger flatIndex = 0;
    if (!PearsCollectionFlatIndexForPath(self, path, &flatIndex))
        return nil;
    (void)flatIndex;
    NSCollectionViewLayout *layout = [self collectionViewLayout];
    SEL selector = sel_registerName("layoutAttributesForItemAtIndexPath:");
    if (layout != nil && [(id)layout respondsToSelector:selector]) {
        id (*send)(id, SEL, id) = (id (*)(id, SEL, id))objc_msgSend;
        return send(layout, selector, path);
    }

    // The built-in flow fallback uses only measured collection-view ivars.
    // Keep its geometry deterministic and avoid changing the public ABI.
    Class attributesClass = objc_getClass("NSCollectionViewLayoutAttributes");
    if (attributesClass == Nil)
        return nil;
    NSUInteger section = 0, item = 0;
    if (!PearsCollectionReadIndexPath(path, &section, &item))
        return nil;
    NSSize itemSize = _minItemSize;
    if (itemSize.width <= 0.0 || itemSize.height <= 0.0)
        itemSize = NSMakeSize(100.0, 100.0);
    NSRect bounds = [self bounds];
    double spacing = 10.0;
    NSUInteger columns = _maxGridColumns;
    if (columns == 0) {
        double available = bounds.size.width + spacing;
        double stride = itemSize.width + spacing;
        columns = stride > 0.0 && available > 0.0
            ? (NSUInteger)(available / stride) : 1;
        if (columns == 0)
            columns = 1;
    }
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    NSUInteger sectionCount = state->sectionCounts[section].unsignedIntegerValue;
    if (_maxGridRows != 0) {
        NSUInteger rowLimit = (NSUInteger)_maxGridRows;
        NSUInteger neededColumns = sectionCount / rowLimit +
            (sectionCount % rowLimit != 0);
        NSUInteger maximumColumns = _maxGridColumns == 0
            ? NSUIntegerMax : (NSUInteger)_maxGridColumns;
        if (neededColumns > columns)
            columns = MIN(neededColumns, maximumColumns);
    }
    NSUInteger row = item / columns;
    NSUInteger column = item % columns;
    NSUInteger rowsBefore = 0;
    for (NSUInteger prior = 0; prior < section; ++prior) {
        NSUInteger count = state->sectionCounts[prior].unsignedIntegerValue;
        NSUInteger rows = count / columns + (count % columns != 0);
        rowsBefore = rows > NSUIntegerMax - rowsBefore
            ? NSUIntegerMax : rowsBefore + rows;
    }
    double rowOffset = ((double)rowsBefore + (double)row) *
        (itemSize.height + spacing);
    double y = bounds.size.height - itemSize.height - rowOffset;
    id attributes = [[attributesClass alloc] init];
    SEL frameSetter = sel_registerName("setFrame:");
    if (![attributes respondsToSelector:frameSetter])
        return nil;
    NSRect frame = NSMakeRect((double)column * (itemSize.width + spacing),
                              y, itemSize.width, itemSize.height);
    ((void (*)(id, SEL, NSRect))objc_msgSend)(attributes, frameSetter, frame);
    SEL pathSetter = sel_registerName("setIndexPath:");
    if ([attributes respondsToSelector:pathSetter])
        ((void (*)(id, SEL, id))objc_msgSend)(attributes, pathSetter, path);
    return attributes;
}

- (NSRect)frameForItemAtIndex:(NSUInteger)index
{
    NSUInteger section = 0;
    NSUInteger item = 0;
    NSRect emptyRect = NSMakeRect(0.0, 0.0, 0.0, 0.0);
    if (!PearsCollectionPathForFlatIndex(self, index, &section, &item))
        return emptyRect;
    id path = PearsCollectionCreateIndexPath(section, item);
    id attributes = [self layoutAttributesForItemAtIndexPath:path];
    SEL frameSelector = sel_registerName("frame");
    if (attributes == nil || ![attributes respondsToSelector:frameSelector])
        return emptyRect;
    return [attributes frame];
}

- (id)layoutAttributesForSupplementaryElementOfKind:(id)kind
                                        atIndexPath:(id)path
{
    NSCollectionViewLayout *layout = [self collectionViewLayout];
    SEL selector = sel_registerName(
        "layoutAttributesForSupplementaryViewOfKind:atIndexPath:");
    if (layout == nil || ![(id)layout respondsToSelector:selector])
        return nil;
    return ((id (*)(id, SEL, id, id))objc_msgSend)(layout, selector, kind, path);
}

- (void)registerClass:(Class)itemClass forItemWithReuseIdentifier:(id)identifier
{
    if (identifier == nil)
        return;
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (itemClass != Nil)
        state->registeredItemClasses[identifier] = itemClass;
    else
        [state->registeredItemClasses removeObjectForKey:identifier];
    // Changing a registration invalidates objects made under the old class.
    [state->reuseQueues removeObjectForKey:identifier];
}

- (void)registerClass:(Class)itemClass forItemWithIdentifier:(id)identifier
{
    [self registerClass:itemClass forItemWithReuseIdentifier:identifier];
}

- (void)registerClass:(Class)viewClass
    forSupplementaryViewOfKind:(id)kind withReuseIdentifier:(id)identifier
{
    NSString *key = PearsSupplementaryRegistrationKey(kind, identifier);
    if (key == nil)
        return;
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (viewClass != Nil)
        state->registeredSupplementaryClasses[key] = viewClass;
    else
        [state->registeredSupplementaryClasses removeObjectForKey:key];
    [state->supplementaryReuseQueues removeObjectForKey:key];
}

- (id)dequeueReusableItemWithReuseIdentifier:(id)identifier
                                forIndexPath:(id)path
{
    return [self makeItemWithIdentifier:identifier forIndexPath:path];
}

- (id)dequeueReusableSupplementaryViewOfKind:(id)kind
                         withReuseIdentifier:(id)identifier
                                forIndexPath:(id)path
{
    return [self makeSupplementaryViewOfKind:kind withIdentifier:identifier
                                forIndexPath:path];
}

- (id)makeItemWithIdentifier:(id)identifier forIndexPath:(id)path
{
    NSUInteger section = 0;
    NSUInteger item = 0;
    if (identifier == nil ||
        !PearsCollectionReadIndexPath(path, &section, &item) ||
        section >= PearsCollectionState(self, YES)->sectionCounts.count ||
        item >= PearsCollectionState(self, YES)->sectionCounts[section].unsignedIntegerValue)
        return nil;

    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    Class itemClass = state->registeredItemClasses[identifier];
    if (itemClass == Nil)
        return nil;
    NSMutableArray *queue = state->reuseQueues[identifier];
    id result = queue.lastObject;
    if (result != nil) {
        [queue removeLastObject];
        SEL prepareSelector = sel_registerName("prepareForReuse");
        if ([result respondsToSelector:prepareSelector]) {
            void (*send)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
            send(result, prepareSelector);
        }
    } else {
        result = [[itemClass alloc] init];
    }
    if ([result respondsToSelector:@selector(setRepresentedObject:)]) {
        id representedObject = [self itemAtIndexPath:path];
        void (*send)(id, SEL, id) =
            (void (*)(id, SEL, id))objc_msgSend;
        send(result, sel_registerName("setRepresentedObject:"), representedObject);
    }
    return result;
}

- (void)reuseItem:(id)item withIdentifier:(id)identifier
{
    if (item == nil || identifier == nil)
        return;
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (state->registeredItemClasses[identifier] != object_getClass(item))
        return;
    NSMutableArray *queue = state->reuseQueues[identifier];
    if (queue == nil) {
        queue = [[NSMutableArray alloc] init];
        state->reuseQueues[identifier] = queue;
    }
    [queue addObject:item];
}

- (id)makeSupplementaryViewOfKind:(id)kind withIdentifier:(id)identifier
                      forIndexPath:(id)path
{
    NSUInteger section = 0;
    NSUInteger item = 0;
    NSString *key = PearsSupplementaryRegistrationKey(kind, identifier);
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (key == nil || !PearsCollectionReadIndexPath(path, &section, &item) ||
        section >= state->sectionCounts.count)
        return nil;
    Class viewClass = state->registeredSupplementaryClasses[key];
    if (viewClass == Nil)
        return nil;
    NSMutableArray *queue = state->supplementaryReuseQueues[key];
    id result = queue.lastObject;
    if (result != nil) {
        [queue removeLastObject];
        SEL prepareSelector = sel_registerName("prepareForReuse");
        if ([result respondsToSelector:prepareSelector]) {
            void (*send)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
            send(result, prepareSelector);
        }
    } else {
        result = [[viewClass alloc] init];
    }
    return result;
}

- (id)supplementaryViewOfKind:(id)kind atIndexPath:(id)path
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    SEL provider = sel_registerName(
        "collectionView:viewForSupplementaryElementOfKind:atIndexPath:");
    if (state->dataSource != nil &&
        [state->dataSource respondsToSelector:provider]) {
        id (*send)(id, SEL, id, id, id) =
            (id (*)(id, SEL, id, id, id))objc_msgSend;
        return send(state->dataSource, provider, self, kind, path);
    }
    // A registered class is a useful fallback for layouts whose supplementary
    // data is entirely view-driven. Match by kind without assuming a
    // particular reuse identifier.
    if (![kind isKindOfClass:[NSString class]])
        return nil;
    NSString *prefix = [kind stringByAppendingString:@"\x1f"];
    for (id key in state->registeredSupplementaryClasses) {
        if (![key hasPrefix:prefix])
            continue;
        NSString *identifier = [key substringFromIndex:prefix.length];
        return [self makeSupplementaryViewOfKind:kind
                                  withIdentifier:identifier
                                     forIndexPath:path];
    }
    return nil;
}

- (void)reuseSupplementaryView:(id)view forElementKind:(id)kind
                withIdentifier:(id)identifier
{
    NSString *key = PearsSupplementaryRegistrationKey(kind, identifier);
    if (view == nil || key == nil)
        return;
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (state->registeredSupplementaryClasses[key] != object_getClass(view))
        return;
    NSMutableArray *queue = state->supplementaryReuseQueues[key];
    if (queue == nil) {
        queue = [[NSMutableArray alloc] init];
        state->supplementaryReuseQueues[key] = queue;
    }
    [queue addObject:view];
}

- (id)hitTest:(NSPoint)point
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    for (NSUInteger flat = 0; flat < state->totalItems; ++flat) {
        NSRect frame = [self frameForItemAtIndex:flat];
        if (!NSPointInRect(point, frame))
            continue;
        NSUInteger section = 0, item = 0;
        if (!PearsCollectionPathForFlatIndex(self, flat, &section, &item))
            return nil;
        id path = PearsCollectionCreateIndexPath(section, item);
        id represented = state->displayedByPath[path];
        id itemView = [represented respondsToSelector:@selector(view)]
            ? [represented view] : represented;
        if ([itemView respondsToSelector:@selector(hitTest:)]) {
            id (*send)(id, SEL, NSPoint) =
                (id (*)(id, SEL, NSPoint))objc_msgSend;
            id hit = send(itemView, @selector(hitTest:), point);
            if (hit != nil)
                return hit;
        }
        return itemView ?: self;
    }
    return [super hitTest:point];
}

- (void)_applyItemUpdatesAtIndexPaths:(NSSet *)indexPaths deleting:(BOOL)deleting
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (state->dataSource == nil) {
        [self reloadData];
        return;
    }

    NSArray *oldCounts = [state->sectionCounts copy];
    NSMutableDictionary *updatesBySection = [[NSMutableDictionary alloc] init];
    for (id path in indexPaths) {
        NSUInteger section = 0, item = 0;
        if (!PearsCollectionReadIndexPath(path, &section, &item) ||
            section >= oldCounts.count)
            continue;
        NSUInteger oldCount = [oldCounts[section] unsignedIntegerValue];
        if (deleting ? item >= oldCount : item > oldCount)
            continue;
        NSNumber *sectionKey = @(section);
        NSMutableIndexSet *items = updatesBySection[sectionKey];
        if (items == nil) {
            items = [[NSMutableIndexSet alloc] init];
            updatesBySection[sectionKey] = items;
        }
        [items addIndex:item];
    }

    NSInteger sectionCount = [state->dataSource respondsToSelector:
        @selector(numberOfSectionsInCollectionView:)]
        ? [state->dataSource numberOfSectionsInCollectionView:self] : 1;
    if (sectionCount < 0)
        sectionCount = 0;
    NSMutableArray *newCounts = [[NSMutableArray alloc] init];
    NSUInteger newTotal = 0;
    for (NSInteger section = 0; section < sectionCount; ++section) {
        NSInteger count = [state->dataSource collectionView:self
            numberOfItemsInSection:section];
        NSUInteger bounded = PearsCollectionBoundedCount(count);
        [newCounts addObject:@(bounded)];
        newTotal = bounded > NSUIntegerMax - newTotal
            ? NSUIntegerMax : newTotal + bounded;
    }

    NSMutableDictionary *remapped = [[NSMutableDictionary alloc] init];
    NSMutableIndexSet *newSelection = [[NSMutableIndexSet alloc] init];
    for (id oldPath in state->displayedByPath.allKeys) {
        NSUInteger section = 0, item = 0;
        if (!PearsCollectionReadIndexPath(oldPath, &section, &item) ||
            section >= newCounts.count)
            continue;
        NSIndexSet *changes = updatesBySection[@(section)];
        NSUInteger newItem = item;
        BOOL removed = NO;
        if (changes != nil) {
            NSUInteger changed = [changes firstIndex];
            while (changed != NSNotFound) {
                if (deleting) {
                    if (changed == item) {
                        removed = YES;
                        break;
                    }
                    if (changed < item)
                        --newItem;
                } else if (changed <= item) {
                    ++newItem;
                }
                changed = [changes indexGreaterThanIndex:changed];
            }
        }
        if (removed || newItem >= [newCounts[section] unsignedIntegerValue])
            continue;
        id newPath = PearsCollectionCreateIndexPath(section, newItem);
        if (newPath != nil)
            remapped[newPath] = state->displayedByPath[oldPath];
    }

    NSUInteger oldSelected = _selectionIndexes.firstIndex;
    while (oldSelected != NSNotFound) {
        NSUInteger section = 0, item = 0;
        if (PearsCollectionPathForFlatIndex(self, oldSelected, &section, &item) &&
            section < newCounts.count) {
            NSIndexSet *changes = updatesBySection[@(section)];
            NSUInteger newItem = item;
            BOOL removed = NO;
            NSUInteger changed = changes != nil ? [changes firstIndex] : NSNotFound;
            while (changed != NSNotFound) {
                if (deleting) {
                    if (changed == item) { removed = YES; break; }
                    if (changed < item) --newItem;
                } else if (changed <= item) {
                    ++newItem;
                }
                changed = [changes indexGreaterThanIndex:changed];
            }
            if (!removed && newItem < [newCounts[section] unsignedIntegerValue]) {
                NSUInteger flat = newItem;
                for (NSUInteger prior = 0; prior < section; ++prior)
                    flat += [newCounts[prior] unsignedIntegerValue];
                [newSelection addIndex:flat];
            }
        }
        oldSelected = [_selectionIndexes indexGreaterThanIndex:oldSelected];
    }

    for (id oldPath in state->displayedByPath.allKeys) {
        id oldItem = state->displayedByPath[oldPath];
        if (!PearsCollectionDictionaryContainsIdenticalValue(remapped, oldItem)) {
            id oldView = [oldItem respondsToSelector:@selector(view)]
                ? [oldItem view] : oldItem;
            if (!state->retainRemovedItemsForAnimation) {
                [oldView removeFromSuperview];
                for (id identifier in state->registeredItemClasses) {
                    if (state->registeredItemClasses[identifier] ==
                        object_getClass(oldItem)) {
                        [self reuseItem:oldItem withIdentifier:identifier];
                        break;
                    }
                }
            }
        }
    }
    NSMutableArray *removedItems = [[NSMutableArray alloc] init];
    for (id oldPath in state->displayedByPath.allKeys) {
        id oldItem = state->displayedByPath[oldPath];
        if (!PearsCollectionDictionaryContainsIdenticalValue(remapped, oldItem))
            [removedItems addObject:oldItem];
    }
    _removedItems = [removedItems copy];
    NSMutableIndexSet *addedIndexes = [[NSMutableIndexSet alloc] init];
    if (!deleting) {
        for (NSNumber *sectionKey in updatesBySection) {
            NSUInteger section = sectionKey.unsignedIntegerValue;
            NSIndexSet *insertions = updatesBySection[sectionKey];
            NSUInteger itemIndex = [insertions firstIndex];
            while (itemIndex != NSNotFound && section < newCounts.count) {
                NSUInteger flatIndex = itemIndex;
                for (NSUInteger prior = 0; prior < section; ++prior)
                    flatIndex += [newCounts[prior] unsignedIntegerValue];
                [addedIndexes addIndex:flatIndex];
                itemIndex = [insertions indexGreaterThanIndex:itemIndex];
            }
        }
    }
    _addedItemIndexes = [addedIndexes copy];
    // Publish the new snapshot before resolving inserted flat indexes. The
    // old snapshot is still available above for remapping existing objects.
    [state->sectionCounts removeAllObjects];
    [state->sectionCounts addObjectsFromArray:newCounts];
    state->totalItems = newTotal;
    NSMutableArray *addedItems = [[NSMutableArray alloc] init];
    NSUInteger added = addedIndexes.firstIndex;
    while (added != NSNotFound) {
        NSUInteger section = 0, item = 0;
        if (PearsCollectionPathForFlatIndex(self, added, &section, &item)) {
            id path = PearsCollectionCreateIndexPath(section, item);
            id object = remapped[path];
            if (object == nil) {
                NSRect frame = [self frameForItemAtIndex:added];
                if (NSIntersectsRect(frame, [self bounds])) {
                    SEL provider = sel_registerName(
                        "collectionView:itemForRepresentedObjectAtIndexPath:");
                    if ([state->dataSource respondsToSelector:provider])
                        object = [state->dataSource collectionView:self
                            itemForRepresentedObjectAtIndexPath:path];
                    if (object != nil) {
                        remapped[path] = object;
                        if ([object respondsToSelector:@selector(view)]) {
                            id itemView = [object view];
                            if ([itemView respondsToSelector:@selector(addSubview:)] &&
                                [itemView superview] == nil)
                                [self addSubview:itemView];
                        } else if ([object respondsToSelector:@selector(addSubview:)] &&
                                   [object superview] == nil) {
                            [self addSubview:object];
                        }
                    }
                }
            }
            if (object != nil)
                [addedItems addObject:object];
        }
        added = [addedIndexes indexGreaterThanIndex:added];
    }
    _addedItems = [addedItems copy];
    [state->displayedByPath removeAllObjects];
    [state->displayedByPath addEntriesFromDictionary:remapped];
    [_selectionIndexes removeAllIndexes];
    [_selectionIndexes addIndexes:newSelection];
    PearsCollectionNormalizeSelection(_selectionIndexes, newTotal,
        _cvFlags.selectable, _cvFlags.allowsMultipleSelection,
        _cvFlags.avoidsEmptySelection);

    if (_displayedItems == nil)
        _displayedItems = [[NSMutableArray alloc] init];
    [_displayedItems removeAllObjects];
    for (NSUInteger flat = 0; flat < newTotal; ++flat) {
        NSUInteger section = 0, item = 0;
        id object = [NSNull null];
        if (PearsCollectionPathForFlatIndex(self, flat, &section, &item)) {
            id path = PearsCollectionCreateIndexPath(section, item);
            object = remapped[path] ?: object;
        }
        [_displayedItems addObject:object];
    }
    PearsCollectionInvalidateLayout(self, state);
}

- (void)insertItemsAtIndexPaths:(NSSet *)indexPaths
{
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        context.duration = _animationDuration > 0.0 ? _animationDuration : 0.25;
        context.allowsImplicitAnimation = YES;
        [self _applyItemUpdatesAtIndexPaths:indexPaths deleting:NO];
        [self layout];
    } completionHandler:nil];
}

- (void)deleteItemsAtIndexPaths:(NSSet *)indexPaths
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    __block NSArray *outgoingItems = nil;
    state->retainRemovedItemsForAnimation = YES;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        context.duration = _animationDuration > 0.0 ? _animationDuration : 0.25;
        context.allowsImplicitAnimation = YES;
        [self _applyItemUpdatesAtIndexPaths:indexPaths deleting:YES];
        outgoingItems = [_removedItems copy];
        [self layout];
    } completionHandler:^{
        for (id item in outgoingItems) {
            id itemView = [item respondsToSelector:@selector(view)]
                ? [item view] : item;
            [itemView removeFromSuperview];
            for (id identifier in state->registeredItemClasses) {
                if (state->registeredItemClasses[identifier] ==
                    object_getClass(item)) {
                    [self reuseItem:item withIdentifier:identifier];
                    break;
                }
            }
        }
        state->retainRemovedItemsForAnimation = NO;
    }];
}

- (NSUInteger)draggingEntered:(id)sender
{
    return [self draggingUpdated:sender];
}

- (NSUInteger)draggingUpdated:(id)sender
{
    id delegate = [self delegate];
    SEL validate = sel_registerName(
        "collectionView:validateDrop:proposedIndex:dropOperation:");
    if (sender == nil || ![delegate respondsToSelector:validate]) {
        [self draggingExited:sender];
        return 0;
    }
    NSInteger index = _currentDropIndex < 0 ? 0 : _currentDropIndex;
    NSInteger operation = _currentDropOperation;
    NSUInteger (*send)(id, SEL, id, id, NSInteger *, NSInteger *) =
        (NSUInteger (*)(id, SEL, id, id, NSInteger *, NSInteger *))objc_msgSend;
    NSUInteger result = send(delegate, validate, self, sender, &index, &operation);
    NSUInteger total = PearsCollectionState(self, YES)->totalItems;
    NSInteger maximumIndex = total > (NSUInteger)NSIntegerMax
        ? NSIntegerMax : (NSInteger)total;
    if (result == 0) {
        [self draggingExited:sender];
        return 0;
    }
    if (index < 0)
        index = 0;
    if (index > maximumIndex)
        index = maximumIndex;
    _currentDropIndex = index;
    _currentDropOperation = operation;
    _draggingInfo = sender;
    return result;
}

- (BOOL)prepareForDragOperation:(id)sender
{
    return [self draggingUpdated:sender] != 0;
}

- (BOOL)performDragOperation:(id)sender
{
    id delegate = [self delegate];
    SEL accept = sel_registerName("collectionView:acceptDrop:index:dropOperation:");
    if (sender == nil || ![delegate respondsToSelector:accept]) {
        [self draggingExited:sender];
        return NO;
    }
    BOOL (*send)(id, SEL, id, id, NSInteger, NSInteger) =
        (BOOL (*)(id, SEL, id, id, NSInteger, NSInteger))objc_msgSend;
    BOOL accepted = send(delegate, accept, self, sender, _currentDropIndex,
                         _currentDropOperation);
    [self draggingExited:sender];
    return accepted;
}

- (void)draggingExited:(id)sender
{
    (void)sender;
    _currentDropIndex = -1;
    _currentDropOperation = 0;
    _draggingInfo = nil;
}

- (void)concludeDragOperation:(id)sender
{
    (void)sender;
    _currentDropIndex = -1;
    _currentDropOperation = 0;
    _draggingInfo = nil;
}

- (void)moveLeft:(id)sender
{
    (void)sender;
    PearsCollectionMoveSelection(self, -1, 0);
}
- (void)moveRight:(id)sender
{
    (void)sender;
    PearsCollectionMoveSelection(self, 1, 0);
}
- (void)moveUp:(id)sender
{
    (void)sender;
    PearsCollectionMoveSelection(self, 0, 1);
}
- (void)moveDown:(id)sender
{
    (void)sender;
    PearsCollectionMoveSelection(self, 0, -1);
}

- (void)layout
{
    NSCollectionViewLayout *layout = [self collectionViewLayout];
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    if (state->layingOut)
        return;
    state->layingOut = YES;

    if (state->layoutInvalid) {
        SEL invalidateSelector = sel_registerName("invalidateLayout");
        if (layout != nil && [(id)layout respondsToSelector:invalidateSelector]) {
            void (*invalidate)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
            invalidate(layout, invalidateSelector);
        }
        SEL prepareSelector = sel_registerName("prepareLayout");
        if (layout != nil && [(id)layout respondsToSelector:prepareSelector]) {
            void (*prepare)(id, SEL) = (void (*)(id, SEL))objc_msgSend;
            prepare(layout, prepareSelector);
        }
        state->layoutInvalid = NO;
    }

    if (_displayedItems == nil)
        _displayedItems = [[NSMutableArray alloc] init];
    NSUInteger flatCount = state->totalItems;
    while (_displayedItems.count < flatCount)
        [_displayedItems addObject:[NSNull null]];
    while (_displayedItems.count > flatCount) {
        id old = _displayedItems.lastObject;
        if (old != [NSNull null] && [old respondsToSelector:@selector(removeFromSuperview)])
            [old removeFromSuperview];
        [_displayedItems removeLastObject];
    }
    NSRect visible = [self bounds];
    id clip = [self superview];
    Class clipClass = objc_getClass("NSClipView");
    if (clipClass != Nil && [clip isKindOfClass:clipClass]) {
        if ([clip respondsToSelector:@selector(documentVisibleRect)])
            visible = ((NSRect (*)(id, SEL))objc_msgSend)(clip,
                sel_registerName("documentVisibleRect"));
        else
            visible = [clip bounds];
    }
    // Prefer the layout's visible-elements query so large grids do not require
    // a full item-path geometry scan on each scroll/layout pass.
    NSMutableSet *visiblePaths = nil;
    NSMutableSet *visibleSupplementaryKeys = [[NSMutableSet alloc] init];
    BOOL hasVisibleElementsQuery = NO;
    SEL visibleElementsSelector =
        sel_registerName("layoutAttributesForElementsInRect:");
    if (layout != nil && [(id)layout respondsToSelector:visibleElementsSelector]) {
        NSArray *attributes = ((id (*)(id, SEL, NSRect))objc_msgSend)(
            layout, visibleElementsSelector, visible);
        if ([attributes isKindOfClass:[NSArray class]]) {
            hasVisibleElementsQuery = YES;
            visiblePaths = [[NSMutableSet alloc] init];
            for (id element in attributes) {
                SEL indexPathSelector = sel_registerName("indexPath");
                if ([element respondsToSelector:indexPathSelector]) {
                    id path = ((id (*)(id, SEL))objc_msgSend)(
                        element, indexPathSelector);
                    if (path != nil)
                        [visiblePaths addObject:path];
                }
                SEL kindSelector = sel_registerName("representedElementKind");
                SEL frameSelector = sel_registerName("frame");
                if ([element respondsToSelector:kindSelector] &&
                    [element respondsToSelector:indexPathSelector] &&
                    [element respondsToSelector:frameSelector]) {
                    id kind = ((id (*)(id, SEL))objc_msgSend)(
                        element, kindSelector);
                    id path = ((id (*)(id, SEL))objc_msgSend)(
                        element, indexPathSelector);
                    if (kind != nil && path != nil) {
                        NSString *key = [NSString stringWithFormat:@"%@\x1f%@",
                            kind, path];
                        [visibleSupplementaryKeys addObject:key];
                        id supplementary = state->displayedSupplementaryByKey[key];
                        if (supplementary == nil) {
                            supplementary = [self supplementaryViewOfKind:kind
                                                               atIndexPath:path];
                            if (supplementary != nil)
                                state->displayedSupplementaryByKey[key] = supplementary;
                        }
                        id supplementaryView =
                            [supplementary respondsToSelector:@selector(view)]
                                ? [supplementary view] : supplementary;
                        if ([supplementaryView respondsToSelector:
                                sel_registerName("setFrame:")]) {
                            ((void (*)(id, SEL, NSRect))objc_msgSend)(
                                supplementaryView, sel_registerName("setFrame:"),
                                [element frame]);
                        }
                        if ([supplementaryView respondsToSelector:
                                @selector(superview)] &&
                            [supplementaryView superview] == nil &&
                            [self respondsToSelector:@selector(addSubview:)])
                            [self addSubview:supplementaryView];
                    }
                }
            }
        }
    }
    for (id key in hasVisibleElementsQuery
            ? state->displayedSupplementaryByKey.allKeys : @[]) {
        if ([visibleSupplementaryKeys containsObject:key])
            continue;
        id supplementary = state->displayedSupplementaryByKey[key];
        id supplementaryView = [supplementary respondsToSelector:@selector(view)]
            ? [supplementary view] : supplementary;
        [supplementaryView removeFromSuperview];
        NSString *matchedRegistration = nil;
        NSArray *keyParts = [key componentsSeparatedByString:@"\x1f"];
        NSString *kindPrefix = keyParts.count > 0
            ? [keyParts[0] stringByAppendingString:@"\x1f"] : nil;
        for (id registration in state->registeredSupplementaryClasses) {
            if ([registration isKindOfClass:[NSString class]] &&
                kindPrefix != nil && [registration hasPrefix:kindPrefix]) {
                id supplementaryView =
                    [supplementary respondsToSelector:@selector(view)]
                        ? [supplementary view] : supplementary;
                if (state->registeredSupplementaryClasses[registration] ==
                    object_getClass(supplementaryView)) {
                    matchedRegistration = registration;
                    break;
                }
            }
        }
        if (matchedRegistration != nil) {
            NSMutableArray *queue = state->supplementaryReuseQueues[matchedRegistration];
            if (queue == nil) {
                queue = [[NSMutableArray alloc] init];
                state->supplementaryReuseQueues[matchedRegistration] = queue;
            }
            [queue addObject:supplementary];
        }
        [state->displayedSupplementaryByKey removeObjectForKey:key];
    }
    for (NSUInteger section = 0; section < state->sectionCounts.count; ++section) {
        NSUInteger count = state->sectionCounts[section].unsignedIntegerValue;
        for (NSUInteger item = 0; item < count; ++item) {
            id path = PearsCollectionCreateIndexPath(section, item);
            NSUInteger flat = item;
            for (NSUInteger prior = 0; prior < section; ++prior)
                flat += state->sectionCounts[prior].unsignedIntegerValue;
            if (flat >= _displayedItems.count)
                continue;
            if (visiblePaths != nil && ![visiblePaths containsObject:path] &&
                _displayedItems[flat] == [NSNull null])
                continue;
            id attributes = [self layoutAttributesForItemAtIndexPath:path];
            if (attributes == nil)
                continue;
            SEL frameSelector = sel_registerName("frame");
            if (![attributes respondsToSelector:frameSelector])
                continue;
            NSRect frame = [attributes frame];
            id view = _displayedItems[flat];
            BOOL intersects = NSIntersectsRect(frame, visible);
            if (!intersects) {
                if (view != [NSNull null]) {
                    id itemView = [view respondsToSelector:@selector(view)] ? [view view] : view;
                    [itemView removeFromSuperview];
                    [_displayedItems replaceObjectAtIndex:flat withObject:[NSNull null]];
                    [state->displayedByPath removeObjectForKey:path];
                    NSString *reuseIdentifier = nil;
                    for (id key in state->registeredItemClasses) {
                        if (state->registeredItemClasses[key] == object_getClass(view)) {
                            reuseIdentifier = key;
                            break;
                        }
                    }
                    if (reuseIdentifier != nil)
                        [self reuseItem:view withIdentifier:reuseIdentifier];
                }
                continue;
            }
            if (view == [NSNull null]) {
                id path = PearsCollectionCreateIndexPath(section, item);
                SEL provider = sel_registerName("collectionView:itemForRepresentedObjectAtIndexPath:");
                if (state->dataSource != nil && [state->dataSource respondsToSelector:provider]) {
                    view = [state->dataSource collectionView:self itemForRepresentedObjectAtIndexPath:path];
                } else {
                    Class registeredClass = Nil;
                    for (id key in state->registeredItemClasses)
                        { registeredClass = state->registeredItemClasses[key]; break; }
                    if (registeredClass != Nil)
                        view = [self makeItemWithIdentifier:state->registeredItemClasses.allKeys.firstObject
                                                forIndexPath:path];
                }
                if (view == nil) {
                    _displayedItems[flat] = [NSNull null];
                    continue;
                }
                _displayedItems[flat] = view;
                state->displayedByPath[path] = view;
                if ([view respondsToSelector:@selector(view)])
                    view = [view view];
                if ([view respondsToSelector:@selector(addSubview:)])
                    [self addSubview:view];
                view = _displayedItems[flat];
                if ([view respondsToSelector:@selector(view)])
                    view = [view view];
            } else if ([view respondsToSelector:@selector(view)]) {
                view = [view view];
            }
            if (![view respondsToSelector:sel_registerName("setFrame:")])
                continue;
            void (*setFrame)(id, SEL, NSRect) =
                (void (*)(id, SEL, NSRect))objc_msgSend;
            setFrame(view, sel_registerName("setFrame:"), frame);
            NSUInteger flatSelection = flat;
            id target = _displayedItems[flat];
            BOOL selected = [_selectionIndexes containsIndex:flatSelection];
            for (id candidate in @[target, view]) {
                SEL highlight = sel_registerName("setHighlightState:");
                if ([candidate respondsToSelector:highlight]) {
                    void (*send)(id, SEL, NSInteger) =
                        (void (*)(id, SEL, NSInteger))objc_msgSend;
                    send(candidate, highlight, selected ? 1 : 0);
                }
            }
            if (state->layoutInvalid) {
                // A layout may invalidate itself while preparing visible
                // attributes; defer that work to the next view layout pass.
                [self setNeedsLayout:YES];
            }
        }
    }
    state->layingOut = NO;
}

- (void)setFrameSize:(NSSize)newSize
{
    NSSize oldSize = self.frame.size;
    [super setFrameSize:newSize];
    if (oldSize.width != newSize.width || oldSize.height != newSize.height) {
        PearsCollectionInvalidateLayout(self, PearsCollectionState(self, YES));
    }
}

- (void)invalidateCollectionViewLayout
{
    PearsCollectionViewState *state = PearsCollectionState(self, YES);
    PearsCollectionInvalidateLayout(self, state);
}

- (void)scrollWheel:(id)event
{
    id next = [self nextResponder];
    if ([next respondsToSelector:@selector(scrollWheel:)]) {
        void (*send)(id, SEL, id) = (void (*)(id, SEL, id))objc_msgSend;
        send(next, @selector(scrollWheel:), event);
    }
}

@end
