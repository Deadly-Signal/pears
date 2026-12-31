// SPDX-License-Identifier: MIT
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableColumn.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSView.h>
#import <AppKit/NSTableCellView.h>
#import <AppKit/NSTableHeaderCell.h>
#import <AppKit/NSTableHeaderView.h>
#import <AppKit/NSTableViewRowAction.h>
#import <AppKit/NSEvent.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSIndexSet.h>
#import <Foundation/NSHashTable.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSSortDescriptor.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSButton.h>
#import <AppKit/NSTextField.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSDesktopConstants.h>
#import <Foundation/NSCharacterSet.h>
#import <Foundation/NSNotification.h>
#import <Foundation/NSObject.h>
#import <objc/runtime.h>
#import <objc/message.h>
#include <math.h>
#include <stdlib.h>

static char PearsTableColumnsKey;
static char PearsTableRowCountKey;
static char PearsTableSelectionKey;
static char PearsTableColumnSelectionKey;
static char PearsTableDataSourceMarkerKey;
static char PearsTableDelegateMarkerKey;
static char PearsTableRowHeightKey;
static char PearsTableMultipleSelectionKey;
static char PearsTableEmptySelectionKey;
static char PearsTableBackgroundColorKey;
static char PearsTableLayoutDirectionKey;
static char PearsTableSelectionAnchorKey;
static char PearsTableKeyboardActiveRowKey;
static char PearsTableViewCacheKey;
static char PearsTableGridStyleMaskKey;
static char PearsTableIntercellSpacingKey;
static char PearsTableAlternatingRowsKey;
static char PearsTableRowGeometryCacheKey;
static char PearsTableViewReusePoolsKey;
static char PearsTableViewRegisteredNibsKey;
static char PearsTableViewReuseIdentifierKey;
static char PearsTableViewRowViewCacheKey;
static char PearsTableViewDragRowsKey;
static char PearsTableDropRowKey;
static char PearsTableDropOperationKey;
static char PearsTableDragInfoKey;
static char PearsTableMouseAnchorKey;
static char PearsTableFeedbackStyleKey;
static char PearsTableSortDescriptorsKey;
static char PearsTableTypeAheadKey;
static char PearsTableEditingCellKey;
static char PearsTableLastClickKey;
static char PearsTableHeaderViewKey;
static char PearsTableRowActionsVisibleKey;
static char PearsTableActionButtonMetadataKey;
static char PearsTableRowActionButtonsKey;
static NSMapTable *PearsTableDataSources;
static NSMapTable *PearsTableDelegates;

@interface NSTableView (PearsTableViewReuse)
- (void)_recycleCachedCellViews;
- (void)_updateActionButtonsForRowView:(NSView *)rowView row:(NSInteger)row;
- (void)_performRowActionAtIndex:(NSInteger)actionIndex
                             row:(NSInteger)row edge:(NSInteger)edge;
@end

static NSMapTable *PearsTableWeakMap(const void *key)
{
    @synchronized([NSTableView class]) {
        if (key == &PearsTableDataSourceMarkerKey) {
            if (PearsTableDataSources == nil)
                PearsTableDataSources = [NSMapTable weakToWeakObjectsMapTable];
            return PearsTableDataSources;
        }
        if (PearsTableDelegates == nil)
            PearsTableDelegates = [NSMapTable weakToWeakObjectsMapTable];
        return PearsTableDelegates;
    }
}

static void PearsTableSetWeak(id object, id value, const void *key)
{
    NSMapTable *map = PearsTableWeakMap(key);
    @synchronized(map) {
        if (value == nil)
            [map removeObjectForKey:object];
        else
            [map setObject:value forKey:object];
    }
    objc_setAssociatedObject(object, key, value == nil ? @NO : @YES,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static id PearsTableGetWeak(id object, const void *key)
{
    if (![objc_getAssociatedObject(object, key) boolValue])
        return nil;
    NSMapTable *map = PearsTableWeakMap(key);
    @synchronized(map) {
        return [map objectForKey:object];
    }
}

@implementation NSTableView

// Cache the prefix positions and effective heights together. A delegate may
// supply nonuniform heights, so the cache is rebuilt after geometry changes
// and data reloads rather than assuming the default rowHeight applies.
static NSArray<NSValue *> *PearsTableRowGeometry(NSTableView *table)
{
    NSArray<NSValue *> *cached = objc_getAssociatedObject(table,
        &PearsTableRowGeometryCacheKey);
    if (cached != nil)
        return cached;

    NSUInteger rowCount = table.numberOfRows > 0 ?
        (NSUInteger)table.numberOfRows : 0;
    NSMutableArray<NSValue *> *frames =
        [[NSMutableArray alloc] initWithCapacity:rowCount];
    double y = 0.0;
    double spacing = table.intercellSpacing.height;
    for (NSUInteger row = 0; row < rowCount; row++) {
        double height = [table heightOfRow:(NSInteger)row];
        if (!isfinite(height) || height < 0.0)
            height = 0.0;
        [frames addObject:[NSValue valueWithRect:
            NSMakeRect(0.0, y, 0.0, height)]];
        y += height;
        if (row + 1 < rowCount)
            y += spacing;
    }
    cached = [frames copy];
    objc_setAssociatedObject(table, &PearsTableRowGeometryCacheKey, cached,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return cached;
}

static void PearsTableInvalidateRowGeometry(NSTableView *table)
{
    objc_setAssociatedObject(table, &PearsTableRowGeometryCacheKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (id)dataSource { return PearsTableGetWeak(self, &PearsTableDataSourceMarkerKey); }
- (void)setDataSource:(id)value
{
    PearsTableSetWeak(self, value, &PearsTableDataSourceMarkerKey);
    [self reloadData];
}
- (id)delegate { return PearsTableGetWeak(self, &PearsTableDelegateMarkerKey); }
- (void)setDelegate:(id)value
{
    PearsTableSetWeak(self, value, &PearsTableDelegateMarkerKey);
}
- (NSArray<NSTableColumn *> *)tableColumns
{
    return objc_getAssociatedObject(self, &PearsTableColumnsKey) ?: @[];
}
- (NSTableHeaderView *)headerView
{
    NSTableHeaderView *header = objc_getAssociatedObject(self,
        &PearsTableHeaderViewKey);
    if (header == nil) {
        header = [[NSTableHeaderView alloc] initWithFrame:NSZeroRect];
        header.tableView = self;
        objc_setAssociatedObject(self, &PearsTableHeaderViewKey, header,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return header;
}
- (void)setHeaderView:(NSTableHeaderView *)header
{
    NSTableHeaderView *oldHeader = objc_getAssociatedObject(self,
        &PearsTableHeaderViewKey);
    if (oldHeader == header)
        return;
    oldHeader.tableView = nil;
    if (header != nil)
        header.tableView = self;
    objc_setAssociatedObject(self, &PearsTableHeaderViewKey, header,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (signed char)rowActionsVisible
{
    return [objc_getAssociatedObject(self, &PearsTableRowActionsVisibleKey)
        boolValue];
}
- (void)setRowActionsVisible:(signed char)value
{
    objc_setAssociatedObject(self, &PearsTableRowActionsVisibleKey,
        @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSMutableDictionary *rowViews = objc_getAssociatedObject(self,
        &PearsTableViewRowViewCacheKey);
    for (NSNumber *rowKey in rowViews.allKeys) {
        id rowView = rowViews[rowKey];
        SEL setter = sel_registerName("_setShowingActionButtons:");
        if ([rowView respondsToSelector:setter])
            ((void (*)(id, SEL, signed char))objc_msgSend)(rowView, setter,
                                                           value != 0);
        [self _updateActionButtonsForRowView:rowView
            row:rowKey.integerValue];
    }
}
- (NSArray *)sortDescriptors
{
    return objc_getAssociatedObject(self, &PearsTableSortDescriptorsKey) ?: @[];
}
- (void)setSortDescriptors:(NSArray *)descriptors
{
    NSArray *copy = [descriptors isKindOfClass:[NSArray class]] ?
        [descriptors copy] : @[];
    objc_setAssociatedObject(self, &PearsTableSortDescriptorsKey, copy,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    for (NSTableColumn *column in self.tableColumns) {
        NSTableHeaderCell *header = column.headerCell;
        NSSortDescriptor *match = nil;
        NSUInteger priority = 0;
        for (NSSortDescriptor *descriptor in copy) {
            if ([descriptor.key isEqual:column.sortDescriptorPrototype.key]) {
                match = descriptor;
                break;
            }
            priority++;
        }
        SEL update = sel_registerName(
            "_setSortable:showSortIndicator:ascending:priority:highlightForSort:");
        if ([header respondsToSelector:update])
            ((void (*)(id, SEL, signed char, signed char, signed char,
                       long long, signed char))objc_msgSend)(
                header, update, column.sortDescriptorPrototype != nil,
                match != nil, match == nil || match.ascending,
                (long long)priority, match != nil);
    }
    [self setNeedsDisplay:YES];
}
- (long long)numberOfColumns
{
    return (long long)self.tableColumns.count;
}
static void PearsTableSetColumns(NSTableView *table,
                                 NSArray<NSTableColumn *> *columns)
{
    NSMutableArray *valid = [[NSMutableArray alloc] init];
    for (id column in columns ?: @[])
        if ([column isKindOfClass:[NSTableColumn class]] &&
            ![valid containsObject:column])
            [valid addObject:column];
    objc_setAssociatedObject(table, &PearsTableColumnsKey, [valid copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (long long)numberOfRows
{
    return [objc_getAssociatedObject(self, &PearsTableRowCountKey) longLongValue];
}
- (long long)selectedRow
{
    NSUInteger firstIndex = self.selectedRowIndexes.firstIndex;
    return firstIndex == NSNotFound ? -1 : (long long)firstIndex;
}
- (long long)selectedColumn
{
    NSUInteger firstIndex = self.selectedColumnIndexes.firstIndex;
    return firstIndex == NSNotFound ? -1 : (long long)firstIndex;
}
- (double)rowHeight
{
    id value = objc_getAssociatedObject(self, &PearsTableRowHeightKey);
    return value == nil ? 17.0 : [value doubleValue];
}
- (void)setRowHeight:(double)value
{
    if (!isfinite(value) || value < 0.0)
        value = 0.0;
    if (self.rowHeight == value)
        return;
    objc_setAssociatedObject(self, &PearsTableRowHeightKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    PearsTableInvalidateRowGeometry(self);
    [self _recycleCachedCellViews];
    [self setNeedsDisplay:YES];
}
- (double)heightOfRow:(NSInteger)row
{
    if (row < 0 || row >= self.numberOfRows)
        return 0.0;
    id delegate = self.delegate;
    SEL selector = @selector(tableView:heightOfRow:);
    if ([delegate respondsToSelector:selector]) {
        double height = [delegate tableView:self heightOfRow:row];
        return isfinite(height) && height >= 0.0 ? height : 0.0;
    }
    return self.rowHeight;
}
- (NSRect)rectOfRow:(NSInteger)row
{
    if (row < 0 || row >= self.numberOfRows)
        return NSZeroRect;

    NSRect frame = PearsTableRowGeometry(self)[(NSUInteger)row].rectValue;
    double width = 0.0;
    NSSize spacing = self.intercellSpacing;
    for (NSTableColumn *column in self.tableColumns)
        if (!column.isHidden)
            width += MAX(0.0, column.width);
    if (self.tableColumns.count > 1)
        width += spacing.width * (double)(self.tableColumns.count - 1);
    return NSMakeRect(0.0, frame.origin.y, width, frame.size.height);
}
- (NSRect)rectOfColumn:(NSInteger)columnIndex
{
    if (columnIndex < 0 || (NSUInteger)columnIndex >= self.tableColumns.count)
        return NSZeroRect;

    NSTableColumn *target = self.tableColumns[(NSUInteger)columnIndex];
    if (target.isHidden)
        return NSZeroRect;
    double x = 0.0;
    BOOL hasVisibleColumn = NO;
    NSSize spacing = self.intercellSpacing;
    for (NSInteger index = 0; index < columnIndex; index++) {
        NSTableColumn *column = self.tableColumns[(NSUInteger)index];
        if (column.isHidden)
            continue;
        if (hasVisibleColumn)
            x += spacing.width;
        x += MAX(0.0, column.width);
        hasVisibleColumn = YES;
    }
    if (hasVisibleColumn)
        x += spacing.width;
    double height = 0.0;
    for (NSInteger row = 0; row < self.numberOfRows; row++)
        height += [self heightOfRow:row];
    if (self.numberOfRows > 1)
        height += spacing.height * (double)(self.numberOfRows - 1);
    return NSMakeRect(x, 0.0, MAX(0.0, target.width), height);
}
- (NSRange)rowsInRect:(NSRect)rect
{
    if (self.numberOfRows <= 0 || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.height) || rect.size.height <= 0.0)
        return NSMakeRange(NSNotFound, 0);

    double rectMinY = rect.origin.y;
    double rectMaxY = rectMinY + rect.size.height;
    if (!isfinite(rectMaxY))
        return NSMakeRange(NSNotFound, 0);
    NSArray<NSValue *> *frames = PearsTableRowGeometry(self);
    // Locate the first row whose lower edge is at or beyond the query start.
    // Prefix geometry is monotonic, so this avoids scanning off-screen rows.
    NSUInteger low = 0;
    NSUInteger high = frames.count;
    while (low < high) {
        NSUInteger middle = low + (high - low) / 2;
        NSRect frame = frames[middle].rectValue;
        if (NSMaxY(frame) <= rectMinY)
            low = middle + 1;
        else
            high = middle;
    }
    NSUInteger first = NSNotFound;
    NSUInteger last = NSNotFound;
    for (NSUInteger row = low; row < frames.count; row++) {
        NSRect frame = frames[row].rectValue;
        if (frame.origin.y >= rectMaxY)
            break;
        double rowMaxY = NSMaxY(frame);
        if (frame.size.height > 0.0 && rowMaxY > rectMinY &&
            frame.origin.y < rectMaxY) {
            if (first == NSNotFound)
                first = row;
            last = row;
        }
    }
    return first == NSNotFound ? NSMakeRange(NSNotFound, 0) :
        NSMakeRange(first, last - first + 1);
}
- (NSInteger)rowAtPoint:(NSPoint)point
{
    if (!isfinite(point.y))
        return -1;
    NSArray<NSValue *> *frames = PearsTableRowGeometry(self);
    NSUInteger low = 0;
    NSUInteger high = frames.count;
    while (low < high) {
        NSUInteger middle = low + (high - low) / 2;
        NSRect frame = frames[middle].rectValue;
        if (point.y < frame.origin.y) {
            high = middle;
        } else if (point.y >= NSMaxY(frame)) {
            low = middle + 1;
        } else {
            return (NSInteger)middle;
        }
    }
    return -1;
}
- (NSInteger)columnAtPoint:(NSPoint)point
{
    if (!isfinite(point.x))
        return -1;
    for (NSInteger column = 0; (NSUInteger)column < self.tableColumns.count;
         column++) {
        NSRect columnRect = [self rectOfColumn:column];
        if (columnRect.size.width > 0.0 && point.x >= NSMinX(columnRect) &&
            point.x < NSMaxX(columnRect))
            return column;
    }
    return -1;
}
- (NSRange)columnsInRect:(NSRect)rect
{
    if (!isfinite(rect.origin.x) || !isfinite(rect.size.width) ||
        rect.size.width <= 0.0)
        return NSMakeRange(NSNotFound, 0);
    double end = NSMaxX(rect);
    if (!isfinite(end))
        return NSMakeRange(NSNotFound, 0);
    NSUInteger first = NSNotFound;
    NSUInteger last = NSNotFound;
    for (NSUInteger index = 0; index < self.tableColumns.count; ++index) {
        NSRect columnRect = [self rectOfColumn:(NSInteger)index];
        if (columnRect.size.width > 0.0 &&
            NSMaxX(columnRect) > rect.origin.x &&
            NSMinX(columnRect) < end) {
            if (first == NSNotFound)
                first = index;
            last = index;
        }
    }
    return first == NSNotFound ? NSMakeRange(NSNotFound, 0) :
        NSMakeRange(first, last - first + 1);
}
- (BOOL)allowsMultipleSelection
{
    return [objc_getAssociatedObject(self, &PearsTableMultipleSelectionKey) boolValue];
}
- (void)setAllowsMultipleSelection:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsTableMultipleSelectionKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSIndexSet *selection = self.selectedRowIndexes;
    if (!value && selection.count > 1) {
        [self selectRowIndexes:[NSIndexSet indexSetWithIndex:selection.firstIndex]
            byExtendingSelection:NO];
    }
}
- (BOOL)allowsEmptySelection
{
    id value = objc_getAssociatedObject(self, &PearsTableEmptySelectionKey);
    return value == nil ? YES : [value boolValue];
}
- (long long)userInterfaceLayoutDirection
{
    return [objc_getAssociatedObject(self, &PearsTableLayoutDirectionKey)
        longLongValue];
}
- (void)setUserInterfaceLayoutDirection:(long long)value
{
    objc_setAssociatedObject(self, &PearsTableLayoutDirectionKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)setAllowsEmptySelection:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsTableEmptySelectionKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSColor *)backgroundColor
{
    return objc_getAssociatedObject(self, &PearsTableBackgroundColorKey);
}
- (void)setBackgroundColor:(NSColor *)color
{
    objc_setAssociatedObject(self, &PearsTableBackgroundColorKey, color,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (unsigned long long)gridStyleMask
{
    return [objc_getAssociatedObject(self, &PearsTableGridStyleMaskKey)
        unsignedLongLongValue] & 0x0fULL;
}
- (void)setGridStyleMask:(unsigned long long)mask
{
    // Tahoe stores only the four low grid-style bits in its flags word.
    objc_setAssociatedObject(self, &PearsTableGridStyleMaskKey,
        @(mask & 0x0fULL), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    PearsTableInvalidateRowGeometry(self);
}
- (NSSize)intercellSpacing
{
    NSValue *value = objc_getAssociatedObject(self,
        &PearsTableIntercellSpacingKey);
    return value == nil ? NSMakeSize(3.0, 2.0) : value.sizeValue;
}
- (void)setIntercellSpacing:(NSSize)spacing
{
    // Keep each axis independently valid; malformed inputs must not poison
    // the value returned to geometry calculations.
    if (!isfinite(spacing.width) || spacing.width < 0.0)
        spacing.width = 0.0;
    if (!isfinite(spacing.height) || spacing.height < 0.0)
        spacing.height = 0.0;
    if (NSEqualSizes(self.intercellSpacing, spacing))
        return;
    objc_setAssociatedObject(self, &PearsTableIntercellSpacingKey,
        [NSValue valueWithSize:spacing], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    PearsTableInvalidateRowGeometry(self);
    [self setNeedsDisplay:YES];
}
- (BOOL)usesAlternatingRowBackgroundColors
{
    return [objc_getAssociatedObject(self, &PearsTableAlternatingRowsKey)
        boolValue];
}
- (void)setUsesAlternatingRowBackgroundColors:(BOOL)value
{
    if (self.usesAlternatingRowBackgroundColors == value)
        return;
    objc_setAssociatedObject(self, &PearsTableAlternatingRowsKey, @(value),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (void)addTableColumn:(NSTableColumn *)column
{
    if (![column isKindOfClass:[NSTableColumn class]] ||
        [self.tableColumns containsObject:column])
        return;
    NSTableView *owner = column.tableView;
    if (owner != nil && owner != self)
        return;
    column.tableView = self;
    PearsTableSetColumns(self, [self.tableColumns arrayByAddingObject:column]);
    [self _recycleCachedCellViews];
    [self setNeedsDisplay:YES];
}
- (void)removeTableColumn:(NSTableColumn *)column
{
    NSUInteger index = [self.tableColumns indexOfObjectIdenticalTo:column];
    if (column == nil || index == NSNotFound)
        return;
    NSMutableArray *columns = [self.tableColumns mutableCopy];
    [columns removeObjectAtIndex:index];
    PearsTableSetColumns(self, columns);
    NSMutableIndexSet *selection = [[NSMutableIndexSet alloc] init];
    NSUInteger selected = self.selectedColumnIndexes.firstIndex;
    while (selected != NSNotFound) {
        if (selected < index)
            [selection addIndex:selected];
        else if (selected > index)
            [selection addIndex:selected - 1];
        selected = [self.selectedColumnIndexes
            indexGreaterThanIndex:selected];
    }
    objc_setAssociatedObject(self, &PearsTableColumnSelectionKey,
        [selection copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (column.tableView == self)
        column.tableView = nil;
    [self _recycleCachedCellViews];
    [self setNeedsDisplay:YES];
}
- (NSInteger)columnWithIdentifier:(id)identifier
{
    if (identifier == nil)
        return -1;
    NSArray<NSTableColumn *> *columns = self.tableColumns;
    for (NSUInteger index = 0; index < columns.count; index++)
        if ([columns[index].identifier isEqual:identifier])
            return (NSInteger)index;
    return -1;
}
- (NSTableColumn *)tableColumnWithIdentifier:(id)identifier
{
    NSInteger index = [self columnWithIdentifier:identifier];
    return index < 0 ? nil : self.tableColumns[(NSUInteger)index];
}
- (id)objectValueForTableColumn:(NSTableColumn *)column row:(NSInteger)row
{
    if (row < 0 || row >= self.numberOfRows || column == nil ||
        ![self.tableColumns containsObject:column])
        return nil;
    id dataSource = self.dataSource;
    SEL selector = @selector(tableView:objectValueForTableColumn:row:);
    if (![dataSource respondsToSelector:selector])
        return nil;
    return [dataSource tableView:self objectValueForTableColumn:column row:row];
}
- (NSCell *)preparedCellAtColumn:(NSInteger)column row:(NSInteger)row
{
    if (column < 0 || (NSUInteger)column >= self.tableColumns.count ||
        row < 0 || row >= self.numberOfRows)
        return nil;
    NSTableColumn *tableColumn = self.tableColumns[(NSUInteger)column];
    id delegate = self.delegate;
    SEL selector = @selector(tableView:dataCellForTableColumn:row:);
    NSCell *cell = [delegate respondsToSelector:selector] ?
        [delegate tableView:self dataCellForTableColumn:tableColumn row:row] :
        [tableColumn dataCellForRow:row];
    if (cell == nil)
        return nil;
    [cell setObjectValue:[self objectValueForTableColumn:tableColumn row:row]];
    return cell;
}
- (NSView *)viewAtColumn:(NSInteger)column row:(NSInteger)row
           makeIfNecessary:(BOOL)makeIfNecessary
{
    if (column < 0 || (NSUInteger)column >= self.tableColumns.count ||
        row < 0 || row >= self.numberOfRows)
        return nil;
    NSTableColumn *tableColumn = self.tableColumns[(NSUInteger)column];
    NSMutableDictionary *cache = objc_getAssociatedObject(self,
        &PearsTableViewCacheKey);
    NSString *cacheKey = [NSString stringWithFormat:@"%ld:%p", (long)row,
        tableColumn];
    NSView *cached = [cache objectForKey:cacheKey];
    if (cached != nil) {
        [self _synchronizeCellView:cached column:column row:row];
        return cached;
    }
    if (!makeIfNecessary)
        return cached;

    NSView *view = [self makeViewForTableColumn:tableColumn row:row];
    if (view != nil) {
        SEL identifierSelector = sel_registerName("identifier");
        id identifier = [view respondsToSelector:identifierSelector] ?
            ((id (*)(id, SEL))objc_msgSend)(view, identifierSelector) : nil;
        if (identifier != nil)
            objc_setAssociatedObject(view, &PearsTableViewReuseIdentifierKey,
                identifier, OBJC_ASSOCIATION_COPY_NONATOMIC);
        if (cache == nil) {
            cache = [[NSMutableDictionary alloc] init];
            objc_setAssociatedObject(self, &PearsTableViewCacheKey, cache,
                                     OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        [cache setObject:view forKey:cacheKey];
        [self _synchronizeCellView:view column:column row:row];
        [view setNeedsDisplay:YES];
    }
    return view;
}
- (void)_synchronizeCellView:(NSView *)view column:(NSInteger)column
                         row:(NSInteger)row
{
    if (view == nil || column < 0 || row < 0 ||
        (NSUInteger)column >= self.tableColumns.count)
        return;
    NSRect rowRect = [self rectOfRow:row];
    NSRect columnRect = [self rectOfColumn:column];
    NSRect frame = NSMakeRect(columnRect.origin.x, rowRect.origin.y,
                              columnRect.size.width, rowRect.size.height);
    [view setFrame:frame];
    if ([view isKindOfClass:[NSTableCellView class]])
    {
        NSTableCellView *cellView = (NSTableCellView *)view;
        [cellView setObjectValue:
            [self objectValueForTableColumn:self.tableColumns[(NSUInteger)column]
                                       row:row]];
        SEL styleSelector = sel_registerName("_setIsGroupRow:isSourceList:followsKeyState:");
        if ([cellView respondsToSelector:styleSelector]) {
            id rowView = [self rowViewAtRow:row makeIfNecessary:NO];
            SEL groupSelector = sel_registerName("isGroupRowStyle");
            signed char isGroup = [rowView respondsToSelector:groupSelector] ?
                ((signed char (*)(id, SEL))[rowView
                    methodForSelector:groupSelector])(rowView, groupSelector) :
                NO;
            ((void (*)(id, SEL, signed char, signed char, signed char))
                [cellView methodForSelector:styleSelector])(cellView,
                    styleSelector, isGroup, NO, NO);
        }
        [cellView setBackgroundStyle:
            [self.selectedRowIndexes containsIndex:(NSUInteger)row] ? 1 : 0];
    }
}
- (void)_performVisibleRowAction:(NSButton *)sender
{
    NSDictionary *metadata = objc_getAssociatedObject(sender,
        &PearsTableActionButtonMetadataKey);
    [self _performRowActionAtIndex:[metadata[@"index"] integerValue]
        row:[metadata[@"row"] integerValue]
        edge:[metadata[@"edge"] integerValue]];
}
- (void)_updateActionButtonsForRowView:(NSView *)rowView row:(NSInteger)row
{
    NSMutableArray *oldButtons = objc_getAssociatedObject(rowView,
        &PearsTableRowActionButtonsKey);
    for (NSView *button in oldButtons)
        [button removeFromSuperview];
    [oldButtons removeAllObjects];
    if (!self.rowActionsVisible || row < 0 || row >= self.numberOfRows)
        return;

    if (oldButtons == nil) {
        oldButtons = [[NSMutableArray alloc] init];
        objc_setAssociatedObject(rowView, &PearsTableRowActionButtonsKey,
            oldButtons, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    for (NSInteger edge = 0; edge < 2; ++edge) {
        NSArray<NSTableViewRowAction *> *actions =
            [self _editActionsForRow:row actionEdge:edge];
        double x = edge == 0 ? 0.0 : NSWidth(rowView.bounds);
        for (NSUInteger index = 0; index < actions.count; ++index) {
            NSTableViewRowAction *action = actions[index];
            NSString *title = action.title ?: @"";
            double width = fmin(NSWidth(rowView.bounds),
                fmax(56.0, (double)title.length * 7.0 + 24.0));
            double height = fmin(28.0, NSHeight(rowView.bounds));
            NSButton *button = [[NSButton alloc] initWithFrame:
                NSMakeRect(0.0, (NSHeight(rowView.bounds) - height) / 2.0,
                           width, height)];
            button.title = title;
            button.image = action.image;
            button.bordered = YES;
            button.target = self;
            button.action = @selector(_performVisibleRowAction:);
            objc_setAssociatedObject(button,
                &PearsTableActionButtonMetadataKey,
                @{@"row": @(row), @"edge": @(edge), @"index": @(index)},
                OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            if (edge == 0) {
                [rowView addSubview:button];
                button.frame = NSMakeRect(x, NSMinY(button.frame), width, height);
                x += width;
            } else {
                x -= width;
                [rowView addSubview:button];
                button.frame = NSMakeRect(x, NSMinY(button.frame), width, height);
            }
            [oldButtons addObject:button];
        }
    }
}
- (NSTableRowView *)rowViewAtRow:(NSInteger)row makeIfNecessary:(BOOL)make
{
    if (row < 0 || row >= self.numberOfRows)
        return nil;
    NSMutableDictionary *cache = objc_getAssociatedObject(self,
        &PearsTableViewRowViewCacheKey);
    NSRange visibleRows = [self rowsInRect:self.bounds];
    if (cache != nil) {
        for (NSNumber *cachedRow in [cache.allKeys copy]) {
            NSUInteger index = cachedRow.unsignedIntegerValue;
            if (visibleRows.location == NSNotFound ||
                index < visibleRows.location ||
                index - visibleRows.location >= visibleRows.length) {
                NSView *staleView = cache[cachedRow];
                SEL prepareSelector = sel_registerName("prepareForReuse");
                if ([staleView respondsToSelector:prepareSelector])
                    ((void (*)(id, SEL))[staleView
                        methodForSelector:prepareSelector])(staleView,
                                                            prepareSelector);
                [cache removeObjectForKey:cachedRow];
            }
        }
    }
    NSNumber *key = @(row);
    NSView *cachedView = cache[key];
    if (cachedView != nil || !make)
        return (NSTableRowView *)cachedView;

    id delegate = self.delegate;
    SEL selector = sel_registerName("_tableView:rowViewForRow:");
    if (![delegate respondsToSelector:selector])
        selector = sel_registerName("tableView:rowViewForRow:");
    NSView *candidate = nil;
    if ([delegate respondsToSelector:selector])
        candidate = ((id (*)(id, SEL, id, NSInteger))objc_msgSend)(
            delegate, selector, self, row);
    else {
        id dataSource = self.dataSource;
        SEL provider = sel_registerName("_tableView:rowViewForRow:");
        if ([dataSource respondsToSelector:provider])
            candidate = ((id (*)(id, SEL, id, NSInteger))objc_msgSend)(
                dataSource, provider, self, row);
    }
    if (candidate == nil)
        return nil;
    if (![candidate isKindOfClass:NSClassFromString(@"NSTableRowView")])
        return nil;
    NSView *view = candidate;
    if (cache == nil) {
        cache = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(self, &PearsTableViewRowViewCacheKey, cache,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    cache[key] = view;
    [view setFrame:[self rectOfRow:row]];
    SEL selectedSelector = sel_registerName("setSelected:");
    if ([view respondsToSelector:selectedSelector])
        ((void (*)(id, SEL, signed char))[view methodForSelector:selectedSelector])
            (view, selectedSelector,
             [self.selectedRowIndexes containsIndex:(NSUInteger)row]);
    SEL groupSelector = sel_registerName("tableView:isGroupRow:");
    SEL setGroupSelector = sel_registerName("setGroupRowStyle:");
    if ([view respondsToSelector:setGroupSelector]) {
        BOOL isGroup = [delegate respondsToSelector:groupSelector] &&
            ((BOOL (*)(id, SEL, id, NSInteger))[delegate
                methodForSelector:groupSelector])(delegate, groupSelector,
                                                    self, row);
        ((void (*)(id, SEL, signed char))[view
            methodForSelector:setGroupSelector])(view, setGroupSelector,
                                                  isGroup);
    }
    SEL previousSelector = sel_registerName("setPreviousRowSelected:");
    SEL nextSelector = sel_registerName("setNextRowSelected:");
    BOOL previousSelected = row > 0 &&
        [self.selectedRowIndexes containsIndex:(NSUInteger)(row - 1)];
    BOOL nextSelected = row + 1 < self.numberOfRows &&
        [self.selectedRowIndexes containsIndex:(NSUInteger)(row + 1)];
    if ([view respondsToSelector:previousSelector])
        ((void (*)(id, SEL, signed char))[view
            methodForSelector:previousSelector])(view, previousSelector,
                                                  previousSelected);
    if ([view respondsToSelector:nextSelector])
        ((void (*)(id, SEL, signed char))[view
            methodForSelector:nextSelector])(view, nextSelector,
                                               nextSelected);
    SEL actionsSelector = sel_registerName("_setShowingActionButtons:");
    if ([view respondsToSelector:actionsSelector])
        ((void (*)(id, SEL, signed char))objc_msgSend)(view, actionsSelector,
                                                       self.rowActionsVisible);
    [self _updateActionButtonsForRowView:view row:row];
    return (NSTableRowView *)view;
}
- (NSView *)makeViewForTableColumn:(NSTableColumn *)column row:(NSInteger)row
{
    if (column == nil || row < 0 || row >= self.numberOfRows ||
        ![self.tableColumns containsObject:column])
        return nil;
    id delegate = self.delegate;
    SEL selector = @selector(tableView:viewForTableColumn:row:);
    NSView *view = nil;
    if ([delegate respondsToSelector:selector])
        view = [delegate tableView:self viewForTableColumn:column row:row];
    else {
        id dataSource = self.dataSource;
        SEL provider = sel_registerName(
            "_tableView:viewForTableColumn:row:");
        if ([dataSource respondsToSelector:provider])
            view = ((id (*)(id, SEL, id, id, NSInteger))objc_msgSend)(
                dataSource, provider, self, column, row);
    }
    return [view isKindOfClass:[NSView class]] ? view : nil;
}
- (NSView *)makeViewWithIdentifier:(id)identifier owner:(id)owner
{
    if (identifier == nil)
        return nil;
    NSMutableDictionary *pools = objc_getAssociatedObject(self,
        &PearsTableViewReusePoolsKey);
    NSMutableArray *pool = [pools[identifier] mutableCopy];
    NSView *view = nil;
    while (pool.count != 0 && view == nil) {
        id candidate = pool.lastObject;
        [pool removeLastObject];
        if ([candidate isKindOfClass:[NSView class]])
            view = candidate;
    }
    if (pool.count == 0)
        [pools removeObjectForKey:identifier];
    else
        pools[identifier] = pool;
    if (view != nil) {
        objc_setAssociatedObject(view, &PearsTableViewReuseIdentifierKey,
            identifier, OBJC_ASSOCIATION_COPY_NONATOMIC);
        return view;
    }

    NSDictionary *registered = objc_getAssociatedObject(self,
        &PearsTableViewRegisteredNibsKey);
    id nib = registered[identifier];
    SEL instantiate = sel_registerName("instantiateWithOwner:topLevelObjects:");
    if (![nib respondsToSelector:instantiate])
        return nil;
    NSArray *objects = nil;
    BOOL loaded = ((BOOL (*)(id, SEL, id, id *))objc_msgSend)(
        nib, instantiate, owner, &objects);
    if (!loaded || ![objects isKindOfClass:[NSArray class]])
        return nil;
    for (id candidate in objects) {
        if (![candidate isKindOfClass:[NSView class]])
            continue;
        SEL identifierSelector = sel_registerName("identifier");
        id candidateIdentifier = [candidate respondsToSelector:identifierSelector] ?
            ((id (*)(id, SEL))objc_msgSend)(candidate, identifierSelector) : nil;
        if (candidateIdentifier != nil &&
            ![candidateIdentifier isEqual:identifier])
            continue;
        view = candidate;
        break;
    }
    if (view != nil)
        objc_setAssociatedObject(view, &PearsTableViewReuseIdentifierKey,
            identifier, OBJC_ASSOCIATION_COPY_NONATOMIC);
    return view;
}
- (void)registerNib:(id)nib forIdentifier:(id)identifier
{
    if (identifier == nil)
        return;
    NSMutableDictionary *registered = objc_getAssociatedObject(self,
        &PearsTableViewRegisteredNibsKey);
    if (registered == nil) {
        registered = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(self, &PearsTableViewRegisteredNibsKey,
            registered, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (nib == nil)
        [registered removeObjectForKey:identifier];
    else
        registered[identifier] = nib;
}
- (void)recycleView:(NSView *)view
{
    if (![view isKindOfClass:[NSView class]])
        return;
    id identifier = objc_getAssociatedObject(view,
        &PearsTableViewReuseIdentifierKey);
    if (identifier == nil) {
        SEL identifierSelector = sel_registerName("identifier");
        if ([view respondsToSelector:identifierSelector])
            identifier = ((id (*)(id, SEL))objc_msgSend)(view,
                                                         identifierSelector);
    }
    SEL prepareSelector = sel_registerName("prepareForReuse");
    if ([view respondsToSelector:prepareSelector])
        ((void (*)(id, SEL))objc_msgSend)(view, prepareSelector);
    if (identifier == nil)
        return;
    NSMutableDictionary *pools = objc_getAssociatedObject(self,
        &PearsTableViewReusePoolsKey);
    if (pools == nil) {
        pools = [[NSMutableDictionary alloc] init];
        objc_setAssociatedObject(self, &PearsTableViewReusePoolsKey, pools,
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSMutableArray *pool = pools[identifier];
    if (pool == nil) {
        pool = [[NSMutableArray alloc] init];
        pools[identifier] = pool;
    }
    objc_setAssociatedObject(view, &PearsTableViewReuseIdentifierKey,
        identifier, OBJC_ASSOCIATION_COPY_NONATOMIC);
    if (![pool containsObject:view])
        [pool addObject:view];
}
- (void)_recycleCachedCellViews
{
    NSMutableDictionary *cache = objc_getAssociatedObject(self,
        &PearsTableViewCacheKey);
    NSHashTable *recycled = [NSHashTable hashTableWithOptions:
        NSPointerFunctionsObjectPointerPersonality];
    for (NSView *view in [cache.allValues copy]) {
        if ([recycled containsObject:view])
            continue;
        [recycled addObject:view];
        [self recycleView:view];
    }
    objc_setAssociatedObject(self, &PearsTableViewCacheKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)reloadData
{
    [self _recycleCachedCellViews];
    PearsTableInvalidateRowGeometry(self);
    objc_setAssociatedObject(self, &PearsTableViewRowViewCacheKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    id dataSource = self.dataSource;
    long long count = 0;
    if ([dataSource respondsToSelector:@selector(numberOfRowsInTableView:)])
        count = [dataSource numberOfRowsInTableView:self];
    objc_setAssociatedObject(self, &PearsTableRowCountKey, @(MAX(0, count)),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSMutableIndexSet *valid = [[NSMutableIndexSet alloc] init];
    NSUInteger rowCount = count > 0 ? (NSUInteger)count : 0;
    [self.selectedRowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop) {
        (void)stop;
        if (row < rowCount)
            [valid addIndex:row];
    }];
    [self selectRowIndexes:valid byExtendingSelection:NO];
    NSNumber *active = objc_getAssociatedObject(self,
        &PearsTableKeyboardActiveRowKey);
    if (active != nil && active.longLongValue >= self.numberOfRows)
        objc_setAssociatedObject(self, &PearsTableKeyboardActiveRowKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)_column:(NSTableColumn *)column didResizeFromWidth:(double)oldWidth
{
    (void)column;
    (void)oldWidth;
    [self _invalidateTableGeometry];
    NSMutableDictionary *cache = objc_getAssociatedObject(self,
        &PearsTableViewCacheKey);
    for (NSString *key in [cache.allKeys copy]) {
        NSArray<NSString *> *parts = [key componentsSeparatedByString:@":"];
        if (parts.count != 2)
            continue;
        NSInteger row = parts[0].integerValue;
        NSInteger index = [self.tableColumns indexOfObjectIdenticalTo:column];
        if (row >= 0 && index != NSNotFound)
            [self _synchronizeCellView:cache[key] column:(NSInteger)index row:row];
    }
    id delegate = self.delegate;
    SEL resized = sel_registerName("tableViewColumnDidResize:");
    if ([delegate respondsToSelector:resized])
        ((void (*)(id, SEL, id))[delegate methodForSelector:resized])
            (delegate, resized, self);
}
- (void)_column:(NSTableColumn *)column willResizeToWidth:(double)width
{
    (void)column;
    (void)width;
    /*
     * NSTableColumn owns the public delegate negotiation and invokes it once
     * after this internal notification. Calling it here too caused two
     * callbacks for each resize and discarded the delegate's returned width.
     */
}
- (void)setDraggingRowIndexes:(NSIndexSet *)indexes
{
    NSMutableIndexSet *bounded = [[NSMutableIndexSet alloc] init];
    [indexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop) {
        (void)stop;
        if ((long long)row < self.numberOfRows)
            [bounded addIndex:row];
    }];
    objc_setAssociatedObject(self, &PearsTableViewDragRowsKey, [bounded copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static unsigned long long PearsTableDragMask(id info)
{
    SEL selector = sel_registerName("draggingSourceOperationMask");
    if ([info respondsToSelector:selector])
        return ((unsigned long long (*)(id, SEL))[info methodForSelector:selector])
            (info, selector);
    return 0x0f;
}

- (unsigned long long)draggingDestinationFeedbackStyle
{
    return [objc_getAssociatedObject(self, &PearsTableFeedbackStyleKey)
        unsignedLongLongValue];
}
- (void)setDraggingDestinationFeedbackStyle:(unsigned long long)style
{
    if (self.draggingDestinationFeedbackStyle == style)
        return;
    objc_setAssociatedObject(self, &PearsTableFeedbackStyleKey, @(style),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (self.dropRow >= 0)
        [self setDropRow:self.dropRow dropOperation:self.dropOperation];
    [self setNeedsDisplay:YES];
}
- (NSInteger)dropRow
{
    id value = objc_getAssociatedObject(self, &PearsTableDropRowKey);
    return value == nil ? -1 : [value integerValue];
}
- (unsigned long long)dropOperation
{
    return [objc_getAssociatedObject(self, &PearsTableDropOperationKey)
        unsignedLongLongValue];
}
- (void)setDropRow:(NSInteger)row dropOperation:(unsigned long long)operation
{
    if (row < -1 || row > self.numberOfRows)
        row = -1;
    NSInteger prior = self.dropRow;
    unsigned long long priorOperation = self.dropOperation;
    if (prior == row && priorOperation == operation)
        return;
    if (prior >= 0) {
        id view = [self rowViewAtRow:prior makeIfNecessary:NO];
        SEL target = sel_registerName("setTargetForDropOperation:");
        SEL emphasized = sel_registerName("setEmphasizedForDropOperation:");
        if ([view respondsToSelector:target])
            ((void (*)(id, SEL, signed char))[view methodForSelector:target])
                (view, target, NO);
        if ([view respondsToSelector:emphasized])
            ((void (*)(id, SEL, signed char))[view methodForSelector:emphasized])
                (view, emphasized, NO);
    }
    objc_setAssociatedObject(self, &PearsTableDropRowKey,
        row < 0 ? nil : @(row), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsTableDropOperationKey, @(operation),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (row >= 0) {
        id view = [self rowViewAtRow:row makeIfNecessary:YES];
        SEL style = sel_registerName("setDraggingDestinationFeedbackStyle:");
        SEL target = sel_registerName("setTargetForDropOperation:");
        SEL emphasized = sel_registerName("setEmphasizedForDropOperation:");
        if ([view respondsToSelector:style])
            ((void (*)(id, SEL, long long))[view methodForSelector:style])
                (view, style, (long long)self.draggingDestinationFeedbackStyle);
        if ([view respondsToSelector:target])
            ((void (*)(id, SEL, signed char))[view methodForSelector:target])
                (view, target, YES);
        if ([view respondsToSelector:emphasized])
            ((void (*)(id, SEL, signed char))[view methodForSelector:emphasized])
                (view, emphasized, operation == 1);
    }
    [self setNeedsDisplay:YES];
}
- (unsigned long long)draggingEntered:(id)info
{
    objc_setAssociatedObject(self, &PearsTableDragInfoKey, info,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return [self draggingUpdated:info];
}
- (unsigned long long)draggingUpdated:(id)info
{
    // Drag destination methods are traditionally supplied by the data source.
    // Permit delegate-based table wrappers as a fallback without shadowing an
    // implemented data-source callback.
    id source = self.dataSource;
    id destination = self.delegate;
    SEL validate = sel_registerName(
        "tableView:validateDrop:proposedRow:proposedDropOperation:");
    id receiver = [source respondsToSelector:validate] ? source :
        ([destination respondsToSelector:validate] ? destination : nil);
    if (info == nil || receiver == nil) {
        [self setDropRow:-1 dropOperation:0];
        return 0;
    }
    NSPoint point = NSZeroPoint;
    SEL location = sel_registerName("draggingLocation");
    if ([info respondsToSelector:location])
        point = ((NSPoint (*)(id, SEL))[info methodForSelector:location])(info, location);
    point = [self convertPoint:point fromView:nil];
    NSInteger row = [self rowAtPoint:point];
    unsigned long long operation = 0;
    NSInteger proposedRow = row < 0 ? self.numberOfRows : row;
    BOOL accepted = ((BOOL (*)(id, SEL, id, id, NSInteger,
                               unsigned long long *))
        [receiver methodForSelector:validate])(receiver, validate, self, info,
                                                proposedRow, &operation);
    if (!accepted) {
        [self setDropRow:-1 dropOperation:0];
        return 0;
    }
    [self setDropRow:proposedRow dropOperation:operation];
    return PearsTableDragMask(info);
}
- (void)draggingExited:(id)info
{
    (void)info;
    objc_setAssociatedObject(self, &PearsTableDragInfoKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setDropRow:-1 dropOperation:0];
}
- (BOOL)prepareForDragOperation:(id)info
{
    return info != nil && self.dropRow >= 0;
}
- (BOOL)performDragOperation:(id)info
{
    NSInteger row = self.dropRow;
    if (info == nil || row < 0)
        return NO;
    id source = self.dataSource;
    id destination = self.delegate;
    SEL accept = sel_registerName("tableView:acceptDrop:row:dropOperation:");
    id receiver = [source respondsToSelector:accept] ? source :
        ([destination respondsToSelector:accept] ? destination : nil);
    BOOL result = receiver != nil &&
        ((BOOL (*)(id, SEL, id, id, NSInteger, unsigned long long))
         [receiver methodForSelector:accept])(receiver, accept, self, info, row,
                                               self.dropOperation);
    [self draggingExited:info];
    return result;
}
- (void)concludeDragOperation:(id)info { [self draggingExited:info]; }

- (void)mouseDown:(id)event
{
    NSPoint point = [event locationInWindow];
    NSInteger row = [self rowAtPoint:[self convertPoint:point fromView:nil]];
    if (row < 0) {
        if (self.allowsEmptySelection)
            [self deselectAll:event];
        return;
    }
    NSEventModifierFlags flags = [event modifierFlags];
    if ((flags & NSEventModifierFlagCommand) != 0) {
        if ([self.selectedRowIndexes containsIndex:(NSUInteger)row])
            [self deselectRow:row];
        else
            [self selectRow:row byExtendingSelection:YES];
    } else if ((flags & NSEventModifierFlagShift) != 0 &&
               self.allowsMultipleSelection) {
        NSNumber *anchor = objc_getAssociatedObject(self,
            &PearsTableSelectionAnchorKey);
        NSUInteger first = anchor == nil ? (NSUInteger)row :
            MIN(anchor.unsignedIntegerValue, (NSUInteger)row);
        NSUInteger last = anchor == nil ? (NSUInteger)row :
            MAX(anchor.unsignedIntegerValue, (NSUInteger)row);
        [self selectRowIndexes:[NSIndexSet indexSetWithIndexesInRange:
            NSMakeRange(first, last - first + 1)] byExtendingSelection:NO];
    } else if (![self.selectedRowIndexes containsIndex:(NSUInteger)row]) {
        [self selectRow:row byExtendingSelection:NO];
    }
    objc_setAssociatedObject(self, &PearsTableMouseAnchorKey, @(row),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsTableLastClickKey,
        @{@"row": @(row), @"time": @([event timestamp])},
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if ([event clickCount] > 1) {
        NSInteger columnIndex = [self columnAtPoint:
            [self convertPoint:[event locationInWindow] fromView:nil]];
        if (columnIndex >= 0 &&
            self.tableColumns[(NSUInteger)columnIndex].isEditable) {
            NSView *view = [self viewAtColumn:columnIndex row:row
                makeIfNecessary:YES];
            NSTextField *field = [view isKindOfClass:[NSTableCellView class]]
                ? [(NSTableCellView *)view textField] : nil;
            if (field != nil && field.isEditable) {
                objc_setAssociatedObject(self, &PearsTableEditingCellKey, @(row),
                    OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                [field selectText:self];
            }
        }
    }
}
- (void)mouseDragged:(id)event
{
    NSNumber *anchorValue = objc_getAssociatedObject(self,
        &PearsTableMouseAnchorKey);
    if (anchorValue == nil || !self.allowsMultipleSelection)
        return;
    NSPoint point = [self convertPoint:[event locationInWindow] fromView:nil];
    NSInteger row = [self rowAtPoint:point];
    if (row < 0)
        row = point.y < 0.0 ? 0 : (NSInteger)self.numberOfRows - 1;
    NSUInteger anchor = anchorValue.unsignedIntegerValue;
    NSUInteger destination = (NSUInteger)MAX(0, row);
    NSUInteger first = MIN(anchor, destination);
    NSUInteger last = MAX(anchor, destination);
    [self selectRowIndexes:[NSIndexSet indexSetWithIndexesInRange:
        NSMakeRange(first, last - first + 1)] byExtendingSelection:NO];
    // TODO: Start an NSDraggingSession once the framework's source/session
    // item construction path is available; destination validation is active.
    objc_setAssociatedObject(self, &PearsTableSelectionAnchorKey, @(anchor),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsTableKeyboardActiveRowKey, @(destination),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)mouseUp:(id)event
{
    NSPoint point = [self convertPoint:[event locationInWindow] fromView:nil];
    NSInteger clickedRow = [self rowAtPoint:point];
    if (clickedRow >= 0) {
        SEL doubleAction = sel_registerName("doubleAction");
        SEL action = [event clickCount] > 1 &&
            [self respondsToSelector:doubleAction] ?
            ((SEL (*)(id, SEL))objc_msgSend)(self, doubleAction) : self.action;
        if (action != NULL)
            [self sendAction:action to:self.target];
    }
    NSInteger columnIndex = [self columnAtPoint:point];
    if (columnIndex >= 0) {
        id delegate = self.delegate;
        NSTableColumn *column = self.tableColumns[(NSUInteger)columnIndex];
        SEL clicked = sel_registerName("tableView:didClickTableColumn:");
        if ([delegate respondsToSelector:clicked])
            ((void (*)(id, SEL, id, id))[delegate methodForSelector:clicked])
                (delegate, clicked, self, column);
        NSSortDescriptor *prototype = column.sortDescriptorPrototype;
        if (prototype != nil) {
            NSMutableArray *descriptors = [self.sortDescriptors mutableCopy];
            NSUInteger existing = NSNotFound;
            for (NSUInteger index = 0; index < descriptors.count; index++) {
                NSSortDescriptor *descriptor = descriptors[index];
                if ([descriptor.key isEqual:prototype.key]) {
                    existing = index;
                    break;
                }
            }
            BOOL ascending = existing == NSNotFound ||
                ![(NSSortDescriptor *)descriptors[existing] ascending];
            NSSortDescriptor *replacement = [NSSortDescriptor
                sortDescriptorWithKey:prototype.key ascending:ascending
                selector:prototype.selector];
            if (existing == NSNotFound)
                [descriptors insertObject:replacement atIndex:0];
            else
                descriptors[existing] = replacement;
            [self setSortDescriptors:descriptors];
            SEL sortChanged = sel_registerName("tableView:sortDescriptorsDidChange:");
            if ([delegate respondsToSelector:sortChanged])
                ((void (*)(id, SEL, id, id))[delegate methodForSelector:sortChanged])
                    (delegate, sortChanged, self, descriptors);
        }
    }
    objc_setAssociatedObject(self, &PearsTableMouseAnchorKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)_invalidateTableGeometry
{
    PearsTableInvalidateRowGeometry(self);
    [self _recycleCachedCellViews];
    objc_setAssociatedObject(self, &PearsTableViewRowViewCacheKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}
- (NSIndexSet *)selectedRowIndexes
{
    return objc_getAssociatedObject(self, &PearsTableSelectionKey) ?:
        [NSIndexSet indexSet];
}
- (NSIndexSet *)selectedColumnIndexes
{
    return objc_getAssociatedObject(self, &PearsTableColumnSelectionKey) ?:
        [NSIndexSet indexSet];
}
// TODO: Verify column-selection callback details against the Tahoe cache dump.
- (void)selectColumnIndexes:(NSIndexSet *)indexes
       byExtendingSelection:(BOOL)extend
{
    NSMutableIndexSet *selection = extend
        ? [self.selectedColumnIndexes mutableCopy]
        : [[NSMutableIndexSet alloc] init];
    id delegate = self.delegate;
    SEL shouldSelect = sel_registerName("tableView:shouldSelectTableColumn:");
    [indexes enumerateIndexesUsingBlock:^(NSUInteger index, BOOL *stop) {
        (void)stop;
        if (index >= self.tableColumns.count)
            return;
        NSTableColumn *column = self.tableColumns[index];
        if (column.isHidden)
            return;
        if ([delegate respondsToSelector:shouldSelect] &&
            !((BOOL (*)(id, SEL, id, id))objc_msgSend)(
                delegate, shouldSelect, self, column))
            return;
        [selection addIndex:index];
    }];
    NSIndexSet *previous = self.selectedColumnIndexes;
    if (![previous isEqualToIndexSet:selection]) {
        objc_setAssociatedObject(self, &PearsTableColumnSelectionKey,
            [selection copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self setNeedsDisplay:YES];
        if ([delegate respondsToSelector:
                @selector(tableViewSelectionDidChange:)])
            [delegate tableViewSelectionDidChange:self];
    }
}
- (void)selectColumn:(NSInteger)column byExtendingSelection:(BOOL)extend
{
    if (column < 0 || (NSUInteger)column >= self.tableColumns.count)
        return;
    [self selectColumnIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)column]
         byExtendingSelection:extend];
}
- (void)deselectColumn:(NSInteger)column
{
    if (column < 0 || (NSUInteger)column >= self.tableColumns.count ||
        ![self.selectedColumnIndexes containsIndex:(NSUInteger)column])
        return;
    NSMutableIndexSet *selection = [self.selectedColumnIndexes mutableCopy];
    [selection removeIndex:(NSUInteger)column];
    objc_setAssociatedObject(self, &PearsTableColumnSelectionKey,
        [selection copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
    id delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(tableViewSelectionDidChange:)])
        [delegate tableViewSelectionDidChange:self];
}
- (void)selectRowIndexes:(NSIndexSet *)indexes byExtendingSelection:(BOOL)extend
{
    BOOL shouldExtend = extend && self.allowsMultipleSelection;
    NSMutableIndexSet *selection = shouldExtend ?
        [self.selectedRowIndexes mutableCopy] :
        [[NSMutableIndexSet alloc] init];
    id delegate = self.delegate;
    SEL shouldSelect = @selector(tableView:shouldSelectRow:);
    [indexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop) {
        (void)stop;
        if ((long long)row < self.numberOfRows &&
            (![delegate respondsToSelector:shouldSelect] ||
             [delegate tableView:self shouldSelectRow:(NSInteger)row]) &&
            (self.allowsMultipleSelection || !shouldExtend ||
             selection.count == 0))
            [selection addIndex:row];
    }];
    SEL adjustSelection =
        @selector(tableView:selectionIndexesForProposedSelection:);
    if ([delegate respondsToSelector:adjustSelection]) {
        NSIndexSet *adjusted = [delegate
            tableView:self selectionIndexesForProposedSelection:selection];
        NSMutableIndexSet *bounded = [[NSMutableIndexSet alloc] init];
        if ([adjusted isKindOfClass:[NSIndexSet class]]) {
            [adjusted enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop) {
                (void)stop;
                if ((long long)row < self.numberOfRows)
                    [bounded addIndex:row];
            }];
        }
        selection = bounded;
    }
    NSIndexSet *previous = self.selectedRowIndexes;
    if (!self.allowsMultipleSelection && selection.count > 1) {
        NSUInteger retained = selection.firstIndex;
        [selection removeAllIndexes];
        [selection addIndex:retained];
    }
    if (selection.count == 0 && !self.allowsEmptySelection &&
        previous.count != 0)
        selection = [previous mutableCopy];
    objc_setAssociatedObject(self, &PearsTableSelectionKey, [selection copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    // Keep row/cell presentation state in sync even when the cached view was
    // created before the selection changed.
    NSMutableDictionary *rowViews = objc_getAssociatedObject(self,
        &PearsTableViewRowViewCacheKey);
    for (NSNumber *rowKey in rowViews.allKeys) {
        NSInteger row = rowKey.integerValue;
        id rowView = rowViews[rowKey];
        SEL selectedSelector = sel_registerName("setSelected:");
        if ([rowView respondsToSelector:selectedSelector])
            ((void (*)(id, SEL, signed char))[rowView
                methodForSelector:selectedSelector])(rowView, selectedSelector,
                [selection containsIndex:(NSUInteger)row]);
        SEL previousSelector = sel_registerName("setPreviousRowSelected:");
        SEL nextSelector = sel_registerName("setNextRowSelected:");
        BOOL previousSelected = row > 0 &&
            [selection containsIndex:(NSUInteger)(row - 1)];
        BOOL nextSelected = row + 1 < self.numberOfRows &&
            [selection containsIndex:(NSUInteger)(row + 1)];
        if ([rowView respondsToSelector:previousSelector])
            ((void (*)(id, SEL, signed char))[rowView
                methodForSelector:previousSelector])(rowView,
                    previousSelector, previousSelected);
        if ([rowView respondsToSelector:nextSelector])
            ((void (*)(id, SEL, signed char))[rowView
                methodForSelector:nextSelector])(rowView, nextSelector,
                                                   nextSelected);
    }
    // Cell views may exist without a cached row view (for example when callers
    // request a cell directly). Refresh every cached cell so highlighting does
    // not depend on the order in which viewAtColumn: and rowViewAtRow: ran.
    NSMutableDictionary *cells = objc_getAssociatedObject(self,
        &PearsTableViewCacheKey);
    for (NSString *key in [cells.allKeys copy]) {
        NSArray<NSString *> *parts = [key componentsSeparatedByString:@":"];
        if (parts.count != 2)
            continue;
        NSInteger row = parts[0].integerValue;
        uintptr_t columnPointer = (uintptr_t)strtoull(
            parts[1].UTF8String, NULL, 16);
        if (row < 0 || row >= self.numberOfRows)
            continue;
        for (NSUInteger column = 0; column < self.tableColumns.count; column++) {
            if ((uintptr_t)(__bridge void *)self.tableColumns[column] ==
                columnPointer) {
                [self _synchronizeCellView:cells[key]
                    column:(NSInteger)column row:row];
                break;
            }
        }
    }
    [self setNeedsDisplay:YES];
    if (!shouldExtend) {
        NSUInteger firstIndex = selection.firstIndex;
        objc_setAssociatedObject(self, &PearsTableSelectionAnchorKey,
            firstIndex == NSNotFound ? nil : @(firstIndex),
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsTableKeyboardActiveRowKey,
            firstIndex == NSNotFound ? nil : @(firstIndex),
            OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (![previous isEqualToIndexSet:selection]) {
        [[NSNotificationCenter defaultCenter]
            postNotificationName:NSTableViewSelectionDidChangeNotification
                          object:self];
        if ([delegate respondsToSelector:@selector(tableViewSelectionDidChange:)])
            [delegate tableViewSelectionDidChange:self];
    }
}
- (void)selectRow:(NSInteger)row byExtendingSelection:(BOOL)extend
{
    if (row < 0 || row >= self.numberOfRows)
        return;
    [self selectRowIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)row]
        byExtendingSelection:extend];
}
- (void)deselectRow:(NSInteger)row
{
    if (row < 0 || row >= self.numberOfRows ||
        ![self.selectedRowIndexes containsIndex:(NSUInteger)row] ||
        (!self.allowsEmptySelection && self.selectedRowIndexes.count == 1))
        return;
    NSMutableIndexSet *selection = [self.selectedRowIndexes mutableCopy];
    [selection removeIndex:(NSUInteger)row];
    [self selectRowIndexes:selection byExtendingSelection:NO];
}
- (void)keyDown:(NSEvent *)event
{
    if (event == nil || self.numberOfRows <= 0) {
        [super keyDown:event];
        return;
    }
    NSEventModifierFlags modifiers = event.modifierFlags;
    if ((modifiers & (NSEventModifierFlagCommand | NSEventModifierFlagOption |
                      NSEventModifierFlagControl)) != 0) {
        [super keyDown:event];
        return;
    }

    NSNumber *editingRow = objc_getAssociatedObject(self,
        &PearsTableEditingCellKey);
    if (editingRow != nil && event.keyCode == 53) { // Escape cancels.
        id responder = self.window.firstResponder;
        SEL abort = sel_registerName("abortEditing");
        if ([responder respondsToSelector:abort])
            ((BOOL (*)(id, SEL))objc_msgSend)(responder, abort);
        objc_setAssociatedObject(self, &PearsTableEditingCellKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }
    if (editingRow != nil && event.keyCode == 36) { // Return commits.
        // TODO: Route the committed field-editor value through
        // setObjectValue:forTableColumn:row: after the field-editor delegate
        // bridge is available.
        [self.window endEditingFor:self];
        objc_setAssociatedObject(self, &PearsTableEditingCellKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return;
    }

    NSNumber *activeRow = objc_getAssociatedObject(self,
        &PearsTableKeyboardActiveRowKey);
    long long target = activeRow == nil ? self.selectedRow :
        activeRow.longLongValue;
    long long rowCount = self.numberOfRows;
    BOOL extend = (modifiers & NSEventModifierFlagShift) != 0 &&
                  self.allowsMultipleSelection;
    switch (event.keyCode) {
    case 126: // Up
        target = target < 0 ? rowCount - 1 : target - 1;
        break;
    case 125: // Down
        target = target < 0 ? 0 : target + 1;
        break;
    case 115: // Home
        target = 0;
        break;
    case 119: // End
        target = rowCount - 1;
        break;
    case 116: // Page Up
        target = target < 0 ? 0 : target - MAX(1, (NSInteger)(NSHeight(self.bounds) /
            MAX(1.0, self.rowHeight)));
        break;
    case 121: // Page Down
        target = target < 0 ? 0 : target + MAX(1, (NSInteger)(NSHeight(self.bounds) /
            MAX(1.0, self.rowHeight)));
        break;
    case 123: // Left
    case 124: // Right
        [super keyDown:event];
        return;
    case 36: // Return
    case 120: // F2
        if (target >= 0 && target < rowCount && self.tableColumns.count != 0) {
            NSInteger columnIndex = self.selectedColumn;
            if (columnIndex < 0)
                columnIndex = 0;
            NSTableColumn *column = self.tableColumns[(NSUInteger)columnIndex];
            if (column.isEditable) {
                NSView *view = [self viewAtColumn:columnIndex row:target
                    makeIfNecessary:YES];
                NSTextField *field = [view isKindOfClass:[NSTableCellView class]]
                    ? [(NSTableCellView *)view textField] : nil;
                if (field != nil && field.isEditable) {
                    objc_setAssociatedObject(self, &PearsTableEditingCellKey,
                        @(target), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                    [field selectText:self];
                    return;
                }
            }
        }
        [super keyDown:event];
        return;
    default:
    {
        // Printable unmodified input advances to the first matching row.
        NSString *characters = event.charactersIgnoringModifiers;
        if (characters.length == 0 || event.keyCode < 0) {
            [super keyDown:event];
            return;
        }
        unichar character = [characters characterAtIndex:0];
        if ([[NSCharacterSet alphanumericCharacterSet]
                characterIsMember:character]) {
            NSString *prior = objc_getAssociatedObject(self,
                &PearsTableTypeAheadKey);
            NSString *prefix = prior ?: @"";
            NSString *query = [prefix stringByAppendingString:characters];
            NSInteger start = self.selectedRow < 0 ? 0 :
                (NSInteger)((self.selectedRow + 1) % rowCount);
            for (NSInteger offset = 0; offset < rowCount; ++offset) {
                NSInteger candidate = (start + offset) % rowCount;
                for (NSTableColumn *column in self.tableColumns) {
                    id value = [self objectValueForTableColumn:column
                                                           row:candidate];
                    if ([value isKindOfClass:[NSString class]] &&
                        [value rangeOfString:query
                                     options:NSCaseInsensitiveSearch |
                                         NSAnchoredSearch].location != NSNotFound) {
                        [self selectRow:candidate byExtendingSelection:NO];
                        objc_setAssociatedObject(self, &PearsTableTypeAheadKey,
                            query, OBJC_ASSOCIATION_COPY_NONATOMIC);
                        return;
                    }
                }
            }
            objc_setAssociatedObject(self, &PearsTableTypeAheadKey, characters,
                                     OBJC_ASSOCIATION_COPY_NONATOMIC);
            return;
        }
        [super keyDown:event];
        return;
    }
    }
    if (target < 0 || target >= rowCount)
        return;

    if (extend) {
        NSNumber *storedAnchor = objc_getAssociatedObject(
            self, &PearsTableSelectionAnchorKey);
        NSUInteger anchor = storedAnchor == nil ? (NSUInteger)MAX(0, self.selectedRow) :
            storedAnchor.unsignedIntegerValue;
        NSUInteger destination = (NSUInteger)target;
        NSUInteger first = MIN(anchor, destination);
        NSUInteger last = MAX(anchor, destination);
        NSIndexSet *range = [NSIndexSet indexSetWithIndexesInRange:
            NSMakeRange(first, last - first + 1)];
        [self selectRowIndexes:range byExtendingSelection:NO];
        objc_setAssociatedObject(self, &PearsTableSelectionAnchorKey, @(anchor),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &PearsTableKeyboardActiveRowKey,
            @(destination), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else {
        [self selectRowIndexes:[NSIndexSet indexSetWithIndex:(NSUInteger)target]
            byExtendingSelection:NO];
    }
}

- (void)moveColumn:(NSInteger)oldIndex toColumn:(NSInteger)newIndex
{
    if (oldIndex < 0 || newIndex < 0 ||
        (NSUInteger)oldIndex >= self.tableColumns.count ||
        (NSUInteger)newIndex >= self.tableColumns.count || oldIndex == newIndex)
        return;
    NSMutableArray *columns = [self.tableColumns mutableCopy];
    id column = columns[(NSUInteger)oldIndex];
    [columns removeObjectAtIndex:(NSUInteger)oldIndex];
    [columns insertObject:column atIndex:(NSUInteger)newIndex];
    PearsTableSetColumns(self, columns);
    [self _invalidateTableGeometry];
}

// TODO: Replace view-backed children with tracked AX row/cell proxies when the
// framework's accessibility table element implementation is integrated.
- (id)accessibilityChildren
{
    NSMutableArray *children = [[NSMutableArray alloc] init];
    for (NSInteger row = 0; row < self.numberOfRows; ++row) {
        NSTableRowView *rowView = [self rowViewAtRow:row makeIfNecessary:YES];
        if (rowView != nil)
            [children addObject:rowView];
        else
            for (NSInteger column = 0; (NSUInteger)column < self.tableColumns.count;
                 ++column) {
                NSView *cell = [self viewAtColumn:column row:row makeIfNecessary:YES];
                if (cell != nil)
                    [children addObject:cell];
            }
    }
    return [children copy];
}
- (id)accessibilitySelectedChildren
{
    NSMutableArray *children = [[NSMutableArray alloc] init];
    [self.selectedRowIndexes enumerateIndexesUsingBlock:^(NSUInteger row, BOOL *stop) {
        (void)stop;
        NSTableRowView *view = [self rowViewAtRow:(NSInteger)row
            makeIfNecessary:YES];
        if (view != nil)
            [children addObject:view];
    }];
    return [children copy];
}
- (id)accessibilityValue { return self.selectedRowIndexes; }
- (id)accessibilityRole { return @"AXTable"; }
- (void)deselectAll:(id)sender
{
    (void)sender;
    if (self.allowsEmptySelection)
        [self selectRowIndexes:[NSIndexSet indexSet] byExtendingSelection:NO];
}

- (void)selectAll:(id)sender
{
    (void)sender;
    if (self.numberOfRows <= 0)
        return;

    [self selectRowIndexes:[NSIndexSet indexSetWithIndexesInRange:
        NSMakeRange(0, (NSUInteger)self.numberOfRows)]
        byExtendingSelection:NO];
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSRect clipped = NSIntersectionRect(self.bounds, dirtyRect);
    if (NSIsEmptyRect(clipped))
        return;
    NSColor *base = self.backgroundColor ?: [NSColor windowBackgroundColor];
    [base setFill];
    NSRectFill(clipped);
    for (NSInteger row = 0; row < self.numberOfRows; ++row) {
        NSRect rowRect = [self rectOfRow:row];
        if (NSIsEmptyRect(NSIntersectionRect(rowRect, clipped)))
            continue;
        BOOL selected = [self.selectedRowIndexes containsIndex:(NSUInteger)row];
        if (selected) {
            [[NSColor selectedControlColor] setFill];
            NSRectFill(rowRect);
        } else if (self.usesAlternatingRowBackgroundColors && (row & 1)) {
            [[[NSColor controlBackgroundColor]
                blendedColorWithFraction:0.12 ofColor:base] setFill];
            NSRectFill(rowRect);
        }
        if ((self.gridStyleMask & 0x0c) != 0) {
            [[NSColor controlBackgroundColor] setFill];
            NSRect line = NSMakeRect(NSMinX(rowRect), NSMaxY(rowRect) - 1.0,
                                     NSWidth(rowRect), 1.0);
            NSRectFill(NSIntersectionRect(line, clipped));
        }
    }
    if ((self.gridStyleMask & 0x03) != 0) {
        [[NSColor controlBackgroundColor] setFill];
        for (NSInteger column = 0; (NSUInteger)column < self.tableColumns.count;
             ++column) {
            NSRect columnRect = [self rectOfColumn:column];
            if (columnRect.size.width <= 0.0)
                continue;
            NSRect line = NSMakeRect(NSMaxX(columnRect) - 1.0,
                NSMinY(clipped), 1.0, NSHeight(clipped));
            NSRectFill(NSIntersectionRect(line, clipped));
        }
    }
}

- (NSArray<NSTableViewRowAction *> *)_editActionsForRow:(NSInteger)row
                                              actionEdge:(NSInteger)edge
{
    if (row < 0 || row >= self.numberOfRows)
        return @[];
    id delegate = self.delegate;
    SEL selector = sel_registerName("tableView:rowActionsForRow:edge:");
    if (![delegate respondsToSelector:selector])
        return @[];
    id result = ((id (*)(id, SEL, id, NSInteger, NSInteger))objc_msgSend)(
        delegate, selector, self, row, edge);
    if (![result isKindOfClass:[NSArray class]])
        return @[];
    NSMutableArray *actions = [[NSMutableArray alloc] init];
    for (id action in result)
        if ([action isKindOfClass:[NSTableViewRowAction class]])
            [actions addObject:action];
    return [actions copy];
}

- (void)_performRowActionAtIndex:(NSInteger)actionIndex
                             row:(NSInteger)row edge:(NSInteger)edge
{
    NSArray<NSTableViewRowAction *> *actions =
        [self _editActionsForRow:row actionEdge:edge];
    if (actionIndex < 0 || (NSUInteger)actionIndex >= actions.count)
        return;
    NSTableViewRowAction *action = actions[(NSUInteger)actionIndex];
    NSTableViewRowActionHandler handler = action.handler;
    if (handler != nil)
        handler(action, row);
    self.rowActionsVisible = NO;
}

- (signed char)wantsUpdateLayer
{
    return YES;
}

- (void)updateLayer
{
    id layer = self.layer;
    if (layer == nil)
        return;
    NSColor *color = self.backgroundColor;
    if (color == nil)
        color = [NSColor clearColor];
    if ([color respondsToSelector:sel_registerName("CGColor")]) {
        id cgColor = ((id (*)(id, SEL))[color methodForSelector:
            sel_registerName("CGColor")])(color, sel_registerName("CGColor"));
        SEL backgroundSelector = sel_registerName("setBackgroundColor:");
        if ([layer respondsToSelector:backgroundSelector])
            ((void (*)(id, SEL, id))[layer methodForSelector:
                backgroundSelector])(layer, backgroundSelector, cgColor);
    }
}

- (id)_preferredAppearance
{
    SEL selector = sel_registerName("effectiveAppearance");
    return [self respondsToSelector:selector] ?
        ((id (*)(id, SEL))[self methodForSelector:selector])(self, selector) :
        nil;
}

- (void)viewDidChangeEffectiveAppearance
{
    [super viewDidChangeEffectiveAppearance];
    [self setNeedsDisplay:YES];
    NSMutableDictionary *rows = objc_getAssociatedObject(self,
        &PearsTableViewRowViewCacheKey);
    for (id rowView in rows.allValues)
        if ([rowView respondsToSelector:
                @selector(viewDidChangeEffectiveAppearance)])
            [rowView viewDidChangeEffectiveAppearance];
    NSMutableDictionary *cells = objc_getAssociatedObject(self,
        &PearsTableViewCacheKey);
    for (NSString *key in [cells.allKeys copy]) {
        NSView *cell = cells[key];
        NSArray<NSString *> *parts = [key componentsSeparatedByString:@":"];
        if (parts.count != 2)
            continue;
        NSInteger row = parts[0].integerValue;
        uintptr_t columnPointer = (uintptr_t)strtoull(
            parts[1].UTF8String, NULL, 16);
        NSInteger column = -1;
        for (NSUInteger index = 0; index < self.tableColumns.count; index++) {
            if ((uintptr_t)(__bridge void *)self.tableColumns[index] ==
                columnPointer) {
                column = (NSInteger)index;
                break;
            }
        }
        if (column >= 0)
            [self _synchronizeCellView:cell column:column row:row];
        [cell viewDidChangeEffectiveAppearance];
    }
}

@end
