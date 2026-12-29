// SPDX-License-Identifier: MIT
#import <AppKit/NSTableView.h>
#import <AppKit/NSTableColumn.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsTableColumnsKey;
static char PearsTableRowCountKey;
static char PearsTableSelectionKey;
static char PearsTableDataSourceMarkerKey;
static char PearsTableDelegateMarkerKey;
static char PearsTableRowHeightKey;
static char PearsTableMultipleSelectionKey;
static char PearsTableEmptySelectionKey;
static char PearsTableBackgroundColorKey;
static char PearsTableLayoutDirectionKey;
static NSMapTable *PearsTableDataSources;
static NSMapTable *PearsTableDelegates;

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
    NSArray *selection = objc_getAssociatedObject(self, &PearsTableSelectionKey);
    return selection.count == 0 ? -1 : [selection.firstObject longLongValue];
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
    objc_setAssociatedObject(self, &PearsTableRowHeightKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (BOOL)allowsMultipleSelection
{
    return [objc_getAssociatedObject(self, &PearsTableMultipleSelectionKey) boolValue];
}
- (void)setAllowsMultipleSelection:(BOOL)value
{
    objc_setAssociatedObject(self, &PearsTableMultipleSelectionKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSArray *selection = [self selectedRowIndexes];
    if (!value && selection.count > 1) {
        id first = selection.firstObject;
        [self selectRowIndexes:first == nil ? @[] : @[first]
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
- (void)addTableColumn:(NSTableColumn *)column
{
    if (column == nil || [self.tableColumns containsObject:column])
        return;
    PearsTableSetColumns(self, [self.tableColumns arrayByAddingObject:column]);
}
- (void)removeTableColumn:(NSTableColumn *)column
{
    if (column == nil)
        return;
    NSMutableArray *columns = [self.tableColumns mutableCopy];
    [columns removeObjectIdenticalTo:column];
    PearsTableSetColumns(self, columns);
}
- (void)reloadData
{
    id dataSource = self.dataSource;
    long long count = 0;
    if ([dataSource respondsToSelector:@selector(numberOfRowsInTableView:)])
        count = [dataSource numberOfRowsInTableView:self];
    objc_setAssociatedObject(self, &PearsTableRowCountKey, @(MAX(0, count)),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    NSMutableArray *valid = [[NSMutableArray alloc] init];
    for (NSNumber *row in [self selectedRowIndexes])
        if (row.longLongValue >= 0 && row.longLongValue < count)
            [valid addObject:row];
    [self selectRowIndexes:valid byExtendingSelection:NO];
}
- (NSArray *)selectedRowIndexes
{
    return objc_getAssociatedObject(self, &PearsTableSelectionKey) ?: @[];
}
- (void)selectRowIndexes:(id)indexes byExtendingSelection:(BOOL)extend
{
    NSMutableArray *selection = extend ?
        [[self selectedRowIndexes] mutableCopy] : [[NSMutableArray alloc] init];
    // TODO: Support NSIndexSet directly; this slice accepts array indices.
    if ([indexes isKindOfClass:[NSArray class]]) {
        for (id index in indexes)
            if ([index respondsToSelector:@selector(longLongValue)]) {
                long long row = [index longLongValue];
                if (row >= 0 && row < self.numberOfRows &&
                    ![selection containsObject:index] &&
                    (self.allowsMultipleSelection || selection.count == 0))
                    [selection addObject:index];
            }
    }
    if (selection.count == 0 && !self.allowsEmptySelection &&
        self.numberOfRows > 0)
        [selection addObject:@0];
    objc_setAssociatedObject(self, &PearsTableSelectionKey, [selection copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (void)deselectAll:(id)sender
{
    (void)sender;
    if (self.allowsEmptySelection)
        [self selectRowIndexes:@[] byExtendingSelection:NO];
}

@end
