// SPDX-License-Identifier: MIT
#import <AppKit/NSOutlineView.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNull.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSBezierPath.h>
#import <Foundation/NSNotification.h>
#import <objc/runtime.h>
#include <limits.h>

static char PearsOutlineChildrenCacheKey;
static char PearsOutlineDropItemKey;
static char PearsOutlineDropChildIndexKey;

@interface NSOutlineView (PearsVisibleRows)
- (long long)_visibleItemCount;
- (void)_invalidateTableGeometry;
@end

NSNotificationName const NSOutlineViewItemWillExpandNotification =
    @"NSOutlineViewItemWillExpandNotification";
NSNotificationName const NSOutlineViewItemDidExpandNotification =
    @"NSOutlineViewItemDidExpandNotification";
NSNotificationName const NSOutlineViewItemWillCollapseNotification =
    @"NSOutlineViewItemWillCollapseNotification";
NSNotificationName const NSOutlineViewItemDidCollapseNotification =
    @"NSOutlineViewItemDidCollapseNotification";

@implementation NSOutlineView

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _draggedItems = [[NSMutableArray alloc] init];
        _autoExpandedItems = [[NSMutableArray alloc] init];
        _expandSet = [[NSMutableSet alloc] init];
        _expandSetToExpandItemsInto = [[NSMutableSet alloc] init];
        _trackingRow = -1;
    }
    return self;
}

- (NSTableColumn *)outlineTableColumn { return _outlineTableColumn; }
- (void)setOutlineTableColumn:(NSTableColumn *)column
{
    _outlineTableColumn = column;
    if (column != nil && ![self.tableColumns containsObject:column])
        [self addTableColumn:column];
}
- (double)indentationPerLevel
{
    return _indentationPerLevel == 0 ? 16.0 : _indentationPerLevel;
}
- (void)setIndentationPerLevel:(double)value
{
    if (!isfinite(value) || value < 0.0)
        value = 0.0;
    _indentationPerLevel = (long long)llround(value);
    [self _invalidateTableGeometry];
}
- (BOOL)indentationMarkerFollowsCell { return _indentationMarkerInCell; }
- (void)setIndentationMarkerFollowsCell:(BOOL)value
{
    _indentationMarkerInCell = value;
}
- (BOOL)autoresizesOutlineColumn { return _ovFlags.autoresizesOutlineColumn; }
- (void)setAutoresizesOutlineColumn:(BOOL)value
{
    _ovFlags.autoresizesOutlineColumn = value;
}
- (BOOL)autosaveExpandedItems { return _ovFlags.autoSaveExpandItems; }
- (void)setAutosaveExpandedItems:(BOOL)value
{
    _ovFlags.autoSaveExpandItems = value;
}
- (BOOL)stronglyReferencesItems { return _ovFlags.stronglyReferencesItems; }
- (void)setStronglyReferencesItems:(BOOL)value
{
    _ovFlags.stronglyReferencesItems = value;
}
- (long long)numberOfRows { return _numberOfRows; }
- (void)reloadData
{
    objc_setAssociatedObject(self, &PearsOutlineChildrenCacheKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSArray *previouslyExpanded = [_expandSet allObjects];
    [super reloadData];
    _numberOfRows = super.numberOfRows;

    /*
     * A reload invalidates row entries, not the user's expansion preference.
     * Reconcile that preference against the new data-source tree so removed
     * items do not remain retained as stale expanded state.
     */
    NSMutableSet *existingItems = [[NSMutableSet alloc] init];
    NSMutableArray *pending = [[NSMutableArray alloc] init];
    long long rootCount = [self numberOfChildrenOfItem:nil];
    for (long long index = 0; index < rootCount; ++index) {
        id child = [self child:index ofItem:nil];
        if (child != nil)
            [pending addObject:child];
    }
    while (pending.count != 0) {
        id item = pending.lastObject;
        [pending removeLastObject];
        if ([existingItems containsObject:item])
            continue;
        [existingItems addObject:item];
        long long childCount = [self numberOfChildrenOfItem:item];
        for (long long index = 0; index < childCount; ++index) {
            id child = [self child:index ofItem:item];
            if (child != nil && ![existingItems containsObject:child])
                [pending addObject:child];
        }
    }
    [_expandSet removeAllObjects];
    for (id item in previouslyExpanded) {
        if ([existingItems containsObject:item] && [self isExpandable:item])
            [_expandSet addObject:item];
    }
    // The table data-source row count is not the outline's visible row count:
    // expanded descendants are materialized from the tree and must participate.
    _numberOfRows = [self _visibleItemCount];
    [self _invalidateTableGeometry];
}

- (long long)_visibleItemCount
{
    long long count = 0;
    NSMutableArray *pending = [[NSMutableArray alloc] init];
    long long roots = [self numberOfChildrenOfItem:nil];
    for (long long index = 0; index < roots; ++index) {
        id child = [self child:index ofItem:nil];
        if (child != nil)
            [pending addObject:child];
    }
    NSMutableSet *visited = [[NSMutableSet alloc] init];
    while (pending.count != 0) {
        id item = pending.lastObject;
        [pending removeLastObject];
        if ([visited containsObject:item])
            continue;
        [visited addObject:item];
        if (count == LLONG_MAX)
            return count;
        ++count;
        if ([self isItemExpanded:item]) {
            long long children = [self numberOfChildrenOfItem:item];
            for (long long index = children; index > 0; --index) {
                id child = [self child:index - 1 ofItem:item];
                if (child != nil && ![visited containsObject:child])
                    [pending addObject:child];
            }
        }
    }
    return count;
}
- (long long)rowForItem:(id)item
{
    if (item == nil)
        return -1;
    long long row = 0;
    NSMutableArray *pending = [[NSMutableArray alloc] init];
    long long roots = [self numberOfChildrenOfItem:nil];
    for (long long index = 0; index < roots; ++index) {
        id child = [self child:index ofItem:nil];
        if (child != nil)
            [pending addObject:child];
    }
    while (pending.count != 0) {
        id candidate = pending.firstObject;
        [pending removeObjectAtIndex:0];
        if ([candidate isEqual:item])
            return row;
        ++row;
        if ([self isItemExpanded:candidate]) {
            long long count = [self numberOfChildrenOfItem:candidate];
            for (long long index = count; index > 0; --index) {
                id child = [self child:index - 1 ofItem:candidate];
                if (child != nil)
                    [pending insertObject:child atIndex:0];
            }
        }
    }
    return -1;
}
- (id)itemAtRow:(long long)row
{
    if (row < 0)
        return nil;
    long long current = 0;
    NSMutableArray *pending = [[NSMutableArray alloc] init];
    long long roots = [self numberOfChildrenOfItem:nil];
    for (long long index = roots; index > 0; --index) {
        id child = [self child:index - 1 ofItem:nil];
        if (child != nil)
            [pending addObject:child];
    }
    while (pending.count != 0) {
        id candidate = pending.firstObject;
        [pending removeObjectAtIndex:0];
        if (current++ == row)
            return candidate;
        if ([self isItemExpanded:candidate]) {
            long long count = [self numberOfChildrenOfItem:candidate];
            for (long long index = count; index > 0; --index) {
                id child = [self child:index - 1 ofItem:candidate];
                if (child != nil)
                    [pending insertObject:child atIndex:0];
            }
        }
    }
    return nil;
}
- (id)parentForItem:(id)item
{
    if (item == nil)
        return nil;

    id source = self.dataSource;
    SEL selector = @selector(outlineView:parentForItem:);
    if (source == nil || ![source respondsToSelector:selector])
        return nil;

    id parent = ((id (*)(id, SEL, id, id))[source methodForSelector:selector])
        (source, selector, self, item);
    if (parent == nil || [parent isEqual:item])
        return nil;

    /*
     * The datasource may return an arbitrary object. Confirm that the reported
     * parent actually contains this item before exposing it as the hierarchy.
     */
    long long childCount = [self numberOfChildrenOfItem:parent];
    for (long long index = 0; index < childCount; ++index) {
        id child = [self child:index ofItem:parent];
        if ([child isEqual:item])
            return parent;
    }
    return nil;
}
- (BOOL)isItemExpanded:(id)item
{
    return item != nil && [_expandSet containsObject:item];
}
- (BOOL)isExpandable:(id)item
{
    id source = self.dataSource;
    SEL selector = @selector(outlineView:isItemExpandable:);
    if (source != nil && [source respondsToSelector:selector])
        return ((BOOL (*)(id, SEL, id, id))[source methodForSelector:selector])
            (source, selector, self, item);
    return [self numberOfChildrenOfItem:item] > 0;
}
- (long long)numberOfChildrenOfItem:(id)item
{
    id source = self.dataSource;
    SEL selector = @selector(outlineView:numberOfChildrenOfItem:);
    if (source == nil || ![source respondsToSelector:selector])
        return 0;
    long long count = ((long long (*)(id, SEL, id, id))[source methodForSelector:selector])
        (source, selector, self, item);
    return count < 0 ? 0 : count;
}
- (id)child:(long long)index ofItem:(id)item
{
    if (index < 0 || index >= [self numberOfChildrenOfItem:item])
        return nil;
    NSMutableDictionary *cache = objc_getAssociatedObject(self,
        &PearsOutlineChildrenCacheKey);
    id key = item ?: [NSNull null];
    NSMutableDictionary *children = cache[key];
    NSNumber *childKey = @(index);
    id cachedChild = children[childKey];
    if (cachedChild != nil)
        return cachedChild == [NSNull null] ? nil : cachedChild;

    id source = self.dataSource;
    SEL selector = @selector(outlineView:child:ofItem:);
    if (source == nil || ![source respondsToSelector:selector])
        return nil;
    if (cache == nil) {
        cache = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(self, &PearsOutlineChildrenCacheKey, cache,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (children == nil) {
        children = [[NSMutableDictionary alloc] init];
        cache[key] = children;
    }
    id child = ((id (*)(id, SEL, id, long long, id))
        [source methodForSelector:selector])(source, selector, self, index, item);
    children[childKey] = child ?: [NSNull null];
    id result = children[childKey];
    return result == [NSNull null] ? nil : result;
}
- (long long)childIndexForItem:(id)item
{
    if (item == nil)
        return -1;

    id parent = [self parentForItem:item];
    if (parent == nil)
        return -1;

    long long childCount = [self numberOfChildrenOfItem:parent];
    for (long long index = 0; index < childCount; ++index) {
        id sibling = [self child:index ofItem:parent];
        if ([sibling isEqual:item])
            return index;
    }
    return -1;
}
- (void)expandItem:(id)item { [self expandItem:item expandChildren:NO]; }
- (void)collapseItem:(id)item { [self collapseItem:item collapseChildren:NO]; }
- (void)expandItem:(id)item expandChildren:(BOOL)expandChildren
{
    if (item == nil || ![self isExpandable:item] || [self isItemExpanded:item])
        return;
    SEL shouldExpand = @selector(outlineView:shouldExpandItem:);
    id delegate = self.delegate;
    if (delegate != nil && [delegate respondsToSelector:shouldExpand] &&
        !((BOOL (*)(id, SEL, id, id))[delegate methodForSelector:shouldExpand])
             (delegate, shouldExpand, self, item))
        return;

    SEL willExpand = @selector(outlineViewItemWillExpand:);
    if (delegate != nil && [delegate respondsToSelector:willExpand])
        ((void (*)(id, SEL, id))[delegate methodForSelector:willExpand])
            (delegate, willExpand, item);
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSOutlineViewItemWillExpandNotification
                      object:self
                    userInfo:[NSDictionary dictionaryWithObject:item forKey:@"NSObject"]];

    if (_expandSet == nil)
        _expandSet = [[NSMutableSet alloc] init];
    [_expandSet addObject:item];
    _numberOfRows = [self _visibleItemCount];

    SEL didExpand = @selector(outlineViewItemDidExpand:);
    if (delegate != nil && [delegate respondsToSelector:didExpand])
        ((void (*)(id, SEL, id))[delegate methodForSelector:didExpand])
            (delegate, didExpand, item);
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSOutlineViewItemDidExpandNotification
                      object:self
                    userInfo:[NSDictionary dictionaryWithObject:item forKey:@"NSObject"]];

    if (expandChildren) {
        long long count = [self numberOfChildrenOfItem:item];
        for (long long index = 0; index < count; ++index)
            [self expandItem:[self child:index ofItem:item] expandChildren:YES];
    }
    _numberOfRows = [self _visibleItemCount];
    [self _invalidateTableGeometry];
}
- (void)collapseItem:(id)item collapseChildren:(BOOL)collapseChildren
{
    if (item == nil || ![self isItemExpanded:item])
        return;
    SEL shouldCollapse = @selector(outlineView:shouldCollapseItem:);
    id delegate = self.delegate;
    if (delegate != nil && [delegate respondsToSelector:shouldCollapse] &&
        !((BOOL (*)(id, SEL, id, id))[delegate methodForSelector:shouldCollapse])
             (delegate, shouldCollapse, self, item))
        return;

    SEL willCollapse = @selector(outlineViewItemWillCollapse:);
    if (delegate != nil && [delegate respondsToSelector:willCollapse])
        ((void (*)(id, SEL, id))[delegate methodForSelector:willCollapse])
            (delegate, willCollapse, item);
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSOutlineViewItemWillCollapseNotification
                      object:self
                    userInfo:[NSDictionary dictionaryWithObject:item forKey:@"NSObject"]];

    if (collapseChildren) {
        long long count = [self numberOfChildrenOfItem:item];
        for (long long index = 0; index < count; ++index)
            [self collapseItem:[self child:index ofItem:item] collapseChildren:YES];
    }
    [_expandSet removeObject:item];
    _numberOfRows = [self _visibleItemCount];

    SEL didCollapse = @selector(outlineViewItemDidCollapse:);
    if (delegate != nil && [delegate respondsToSelector:didCollapse])
        ((void (*)(id, SEL, id))[delegate methodForSelector:didCollapse])
            (delegate, didCollapse, item);
    [[NSNotificationCenter defaultCenter]
        postNotificationName:NSOutlineViewItemDidCollapseNotification
                      object:self
                    userInfo:[NSDictionary dictionaryWithObject:item forKey:@"NSObject"]];
    [self _invalidateTableGeometry];
}
- (long long)levelForItem:(id)item
{
    if (item == nil)
        return -1;
    long long level = 0;
    id parent = item;
    while (parent != nil && level < 4096) {
        parent = [self parentForItem:parent];
        if (parent != nil)
            ++level;
    }
    return parent == nil ? level : -1;
}
- (long long)levelForRow:(long long)row
{
    return [self levelForItem:[self itemAtRow:row]];
}

- (void)keyDown:(NSEvent *)event
{
    if (event == nil || self.selectedRow < 0 ||
        (event.keyCode != 123 && event.keyCode != 124)) {
        [super keyDown:event];
        return;
    }
    id item = [self itemAtRow:self.selectedRow];
    if (event.keyCode == 124) {
        if ([self isExpandable:item] && ![self isItemExpanded:item])
            [self expandItem:item];
        else
            [super keyDown:event];
    } else if ([self isItemExpanded:item]) {
        [self collapseItem:item];
    } else {
        id parent = [self parentForItem:item];
        NSInteger parentRow = [self rowForItem:parent];
        if (parentRow >= 0)
            [self selectRow:parentRow byExtendingSelection:NO];
    }
}

- (void)mouseDown:(NSEvent *)event
{
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSInteger row = [self rowAtPoint:point];
    if (row >= 0 && self.outlineTableColumn != nil &&
        [self columnAtPoint:point] >= 0 &&
        (NSUInteger)[self columnAtPoint:point] ==
            [self.tableColumns indexOfObjectIdenticalTo:self.outlineTableColumn]) {
        id item = [self itemAtRow:row];
        NSRect rowRect = [self rectOfRow:row];
        double markerX = NSMinX(rowRect) +
            [self levelForItem:item] * self.indentationPerLevel;
        if (point.x >= markerX && point.x <= markerX + 16.0 &&
            [self isExpandable:item]) {
            if ([self isItemExpanded:item])
                [self collapseItem:item];
            else
                [self expandItem:item];
            return;
        }
    }
    [super mouseDown:event];
}

- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];
    NSTableColumn *column = self.outlineTableColumn;
    NSInteger columnIndex = [self.tableColumns indexOfObjectIdenticalTo:column];
    if (column == nil || columnIndex == NSNotFound)
        return;
    for (NSInteger row = 0; row < self.numberOfRows; ++row) {
        id item = [self itemAtRow:row];
        if (![self isExpandable:item])
            continue;
        NSRect rowRect = [self rectOfRow:row];
        NSRect columnRect = [self rectOfColumn:columnIndex];
        double x = NSMinX(columnRect) +
            [self levelForItem:item] * self.indentationPerLevel + 4.0;
        NSRect marker = NSMakeRect(x, NSMidY(rowRect) - 4.0, 8.0, 8.0);
        if (NSIsEmptyRect(NSIntersectionRect(marker, dirtyRect)))
            continue;
        NSBezierPath *triangle = [NSBezierPath bezierPath];
        if ([self isItemExpanded:item]) {
            [triangle moveToPoint:NSMakePoint(NSMinX(marker), NSMinY(marker))];
            [triangle lineToPoint:NSMakePoint(NSMaxX(marker), NSMinY(marker))];
            [triangle lineToPoint:NSMakePoint(NSMidX(marker), NSMaxY(marker))];
        } else {
            [triangle moveToPoint:NSMakePoint(NSMinX(marker), NSMinY(marker))];
            [triangle lineToPoint:NSMakePoint(NSMaxX(marker), NSMidY(marker))];
            [triangle lineToPoint:NSMakePoint(NSMinX(marker), NSMaxY(marker))];
        }
        [triangle closePath];
        [[NSColor controlTextColor] setFill];
        [triangle fill];
    }
}

- (id)accessibilityRole { return @"AXOutline"; }
- (id)accessibilityChildren
{
    NSMutableArray *children = [[NSMutableArray alloc] init];
    for (NSInteger row = 0; row < self.numberOfRows; ++row) {
        id item = [self itemAtRow:row];
        if (item != nil)
            [children addObject:item];
    }
    return [children copy];
}
- (id)accessibilitySelectedChildren
{
    NSMutableArray *children = [[NSMutableArray alloc] init];
    [self.selectedRowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop) {
        (void)stop;
        id item = [self itemAtRow:(NSInteger)row];
        if (item != nil)
            [children addObject:item];
    }];
    return [children copy];
}
- (id)accessibilityLevel { return @(self.selectedRow < 0 ? -1 :
    [self levelForRow:self.selectedRow]); }

- (void)setDropItem:(id)item dropChildIndex:(long long)index
{
    if (item == nil) {
        objc_setAssociatedObject(self, &PearsOutlineDropItemKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsOutlineDropChildIndexKey, @(-1),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self setDropRow:-1 dropOperation:0];
        return;
    }
    long long count = [self numberOfChildrenOfItem:item];
    if (index < -1 || index > count)
        index = -1;
    objc_setAssociatedObject(self, &PearsOutlineDropItemKey, item,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsOutlineDropChildIndexKey, @(index),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    long long row = [self rowForItem:item];
    if (row < 0 && ![self isItemExpanded:item]) {
        /* A collapsed destination can still accept an insertion at its end. */
        row = [self rowForItem:[self parentForItem:item]];
    }
    [self setDropRow:row dropOperation:index < 0 ? 0 : 1];
}
- (unsigned long long)draggingUpdated:(id)info
{
    unsigned long long operation = [super draggingUpdated:info];
    if (operation == 0) {
        [self setDropItem:nil dropChildIndex:-1];
        return 0;
    }
    long long row = self.dropRow;
    id item = row >= 0 && row < self.numberOfRows ? [self itemAtRow:row] : nil;
    if (item == nil) {
        [self setDropItem:nil dropChildIndex:-1];
        return 0;
    }
    NSPoint point = NSZeroPoint;
    SEL location = sel_registerName("draggingLocation");
    if ([info respondsToSelector:location])
        point = ((NSPoint (*)(id, SEL))[info methodForSelector:location])(info, location);
    point = [self convertPoint:point fromView:nil];
    NSRect rowRect = [self rectOfRow:row];
    long long childIndex = point.y >= NSMidY(rowRect) ?
        [self numberOfChildrenOfItem:item] : -1;
    [self setDropItem:item dropChildIndex:childIndex];
    return operation;
}
- (void)draggingExited:(id)info
{
    [super draggingExited:info];
    objc_setAssociatedObject(self, &PearsOutlineDropItemKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsOutlineDropChildIndexKey, @(-1),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (BOOL)performDragOperation:(id)info
{
    id item = objc_getAssociatedObject(self, &PearsOutlineDropItemKey);
    NSNumber *index = objc_getAssociatedObject(self,
        &PearsOutlineDropChildIndexKey);
    id source = self.dataSource;
    SEL move = sel_registerName("outlineView:acceptDrop:item:childIndex:");
    BOOL accepted = item != nil && index != nil &&
        [source respondsToSelector:move] &&
        ((BOOL (*)(id, SEL, id, id, id, long long))
            [source methodForSelector:move])(source, move, self, info, item,
                index.longLongValue);
    [self draggingExited:info];
    return accepted;
}

@end
