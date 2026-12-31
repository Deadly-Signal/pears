// SPDX-License-Identifier: MIT
#import <AppKit/NSBrowser.h>
#import <AppKit/NSBrowserCell.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSNull.h>
#import <AppKit/NSMatrix.h>
#import <AppKit/NSEvent.h>
#include <limits.h>
#include <math.h>

static NSString * const NSBrowserPathKey = @"path";
static NSString * const NSBrowserSelectedPathKey = @"selectionIndexPath";
static NSString * const NSBrowserSelectionPathsKey = @"selectionIndexPaths";
static NSString * const NSBrowserClickedColumnKey = @"clickedColumn";
static NSString * const NSBrowserClickedRowKey = @"clickedRow";
static NSString * const NSBrowserSelectedColumnKey = @"selectedColumn";
static NSString * const NSBrowserSelectedCellKey = @"selectedCell";
static NSString * const NSBrowserSelectedCellsKey = @"selectedCells";
static NSString * const NSBrowserLastColumnKey = @"lastColumn";
static NSString * const NSBrowserColumnResizingTypeKey = @"columnResizingType";
static NSString * const NSBrowserRowHeightKey = @"rowHeight";
static NSString * const NSBrowserAutosaveNameKey = @"columnsAutosaveName";
static NSString * const NSBrowserBackgroundColorKey = @"backgroundColor";
static NSString * const NSBrowserAllowsTypeSelectKey = @"allowsTypeSelect";
static NSString * const NSBrowserAutohidesScrollerKey = @"autohidesScroller";
static NSString * const NSBrowserColumnLoadingKey = @"loading";
static NSString * const NSBrowserColumnParentKey = @"parent";
static NSString * const NSBrowserPreviewColumnKey = @"previewColumn";

@implementation NSBrowser

+ (Class)cellClass
{
    return [NSBrowserCell class];
}

- (void)setCellClass:(Class)cellClass
{
    if (cellClass == Nil || ![cellClass isSubclassOfClass:[NSBrowserCell class]])
        return;
    _cellPrototype = [[cellClass alloc] init];
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _titles = [[NSMutableArray alloc] init];
        _columns = [[NSMutableArray alloc] init];
        _brAuxiliaryStorage = [[NSMutableDictionary alloc] init];
        _pathSeparator = [@"/" copy];
        _minColumnWidth = 80;
        _maxVisibleColumns = 5;
        _numberOfVisibleColumns = 0;
        _firstVisibleColumn = 0;
        _columnSize = NSMakeSize(0.0, 0.0);
        _brflags.reuseColumns = 1;
        _brflags.isTitled = 1;
        _brflags.hasHorizontalScroller = 1;
        _brflags.prohibitEmptySel = 1;
        NSMutableDictionary *state = _brAuxiliaryStorage;
        state[NSBrowserClickedColumnKey] = @(-1);
        state[NSBrowserClickedRowKey] = @(-1);
        state[NSBrowserSelectedColumnKey] = @(-1);
        state[NSBrowserSelectedCellsKey] = @[];
        state[NSBrowserLastColumnKey] = @(-1);
        state[NSBrowserRowHeightKey] = @17.0;
        state[NSBrowserColumnResizingTypeKey] = @0;
        state[NSBrowserAllowsTypeSelectKey] = @NO;
        state[NSBrowserAutohidesScrollerKey] = @YES;
        state[NSBrowserPreviewColumnKey] = @(-1);
    }
    return self;
}

- (BOOL)isLoaded { return _columns.count != 0; }
- (SEL)doubleAction { return _doubleAction; }
- (void)setDoubleAction:(SEL)action { _doubleAction = action; }
- (id)cellPrototype { return _cellPrototype; }
- (void)setCellPrototype:(id)prototype { _cellPrototype = prototype; }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)delegate { _delegate = delegate; }

- (BOOL)reusesColumns { return _brflags.reuseColumns; }
- (void)setReusesColumns:(BOOL)value { _brflags.reuseColumns = value != NO; }
- (BOOL)hasHorizontalScroller { return _brflags.hasHorizontalScroller; }
- (void)setHasHorizontalScroller:(BOOL)value
{
    _brflags.hasHorizontalScroller = value != NO;
}
- (BOOL)autohidesScroller
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserAutohidesScrollerKey] boolValue];
}
- (void)setAutohidesScroller:(BOOL)value
{
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserAutohidesScrollerKey] = @(value);
}
- (BOOL)separatesColumns { return _brflags.separateColumns; }
- (void)setSeparatesColumns:(BOOL)value
{
    BOOL separates = value != NO;
    if (_brflags.separateColumns == separates)
        return;
    _brflags.separateColumns = separates;
    [self validateVisibleColumns];
    [self setNeedsDisplay:YES];
}
- (BOOL)isTitled { return _brflags.isTitled; }
- (void)setTitled:(BOOL)value
{
    BOOL titled = value != NO;
    if (_brflags.isTitled == titled)
        return;
    _brflags.isTitled = titled;
    [self validateVisibleColumns];
    [self setNeedsDisplay:YES];
}

- (double)minColumnWidth { return _minColumnWidth; }
- (void)setMinColumnWidth:(double)value
{
    if (!isfinite(value) || value < 0.0)
        value = 0.0;
    if (value > SHRT_MAX)
        value = SHRT_MAX;
    _minColumnWidth = (short)ceil(value);
}
- (long long)maxVisibleColumns { return _maxVisibleColumns; }
- (void)setMaxVisibleColumns:(long long)value
{
    if (value < 1)
        value = 1;
    if (value > SHRT_MAX)
        value = SHRT_MAX;
    _maxVisibleColumns = (short)value;
    [self validateVisibleColumns];
}

- (BOOL)allowsMultipleSelection { return _brflags.allowsMultipleSelection; }
- (void)setAllowsMultipleSelection:(BOOL)value
{
    _brflags.allowsMultipleSelection = value != NO;
    if (!value && self.selectionIndexPaths.count > 1)
        self.selectionIndexPaths = @[self.selectionIndexPaths.firstObject];
}
- (BOOL)allowsBranchSelection { return _brflags.allowsBranchSelection; }
- (void)setAllowsBranchSelection:(BOOL)value
{
    _brflags.allowsBranchSelection = value != NO;
}
- (BOOL)allowsEmptySelection { return !_brflags.prohibitEmptySel; }
- (void)setAllowsEmptySelection:(BOOL)value
{
    _brflags.prohibitEmptySel = value == NO;
}
- (BOOL)takesTitleFromPreviousColumn { return _brflags.titleFromPrevious; }
- (void)setTakesTitleFromPreviousColumn:(BOOL)value
{
    _brflags.titleFromPrevious = value != NO;
}
- (BOOL)sendsActionOnArrowKeys { return _brflags.sendActionOnArrowKeys; }
- (void)setSendsActionOnArrowKeys:(BOOL)value
{
    _brflags.sendActionOnArrowKeys = value != NO;
}

- (NSString *)pathSeparator { return _pathSeparator; }
- (void)setPathSeparator:(NSString *)separator
{
    _pathSeparator = separator.length == 0 ? [@"/" copy] : [separator copy];
    NSArray *components = [self _componentsForIndexPath:self.selectionIndexPath ?: @[]];
    if (components.count != 0)
        ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserPathKey] =
            [components componentsJoinedByString:_pathSeparator];
}

- (long long)clickedColumn
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserClickedColumnKey] longLongValue];
}
- (long long)clickedRow
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserClickedRowKey] longLongValue];
}
- (long long)selectedColumn
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserSelectedColumnKey] longLongValue];
}
- (id)selectedCell
{
    return ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserSelectedCellKey];
}
- (NSArray *)selectedCells
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserSelectedCellsKey] copy] ?: @[];
}

- (id)selectionIndexPath
{
    return ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserSelectedPathKey];
}
- (void)setSelectionIndexPath:(id)indexPath
{
    self.selectionIndexPaths = indexPath == nil ? @[] : @[[indexPath copy]];
}
- (NSArray *)selectionIndexPaths
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserSelectionPathsKey] copy] ?: @[];
}
- (void)setSelectionIndexPaths:(NSArray *)paths
{
    NSMutableArray *validPaths = [[NSMutableArray alloc] init];
    for (id candidate in paths) {
        if (![candidate respondsToSelector:@selector(count)] ||
            ![candidate respondsToSelector:@selector(objectAtIndex:)])
            continue;
        NSMutableArray *path = [[NSMutableArray alloc] init];
        BOOL valid = YES;
        for (NSUInteger column = 0; column < [candidate count]; column++) {
            id rowValue = [candidate objectAtIndex:column];
            if (![rowValue respondsToSelector:@selector(longLongValue)]) {
                valid = NO;
                break;
            }
            long long row = [rowValue longLongValue];
            if (row < 0 || row >= [self numberOfRowsInColumn:(long long)column]) {
                valid = NO;
                break;
            }
            [path addObject:@(row)];
        }
        if (valid && path.count != 0 && ![validPaths containsObject:path])
            [validPaths addObject:[path copy]];
        if (!self.allowsMultipleSelection && validPaths.count != 0)
            break;
    }
    NSMutableDictionary *state = (NSMutableDictionary *)_brAuxiliaryStorage;
    NSArray *replacement = [validPaths copy];
    state[NSBrowserSelectionPathsKey] = replacement;
    state[NSBrowserSelectedPathKey] = replacement.firstObject;
    state[NSBrowserSelectedColumnKey] = replacement.count == 0
        ? @(-1) : @((long long)[replacement.firstObject count] - 1);
    NSMutableArray *cells = [[NSMutableArray alloc] init];
    for (NSArray *path in replacement) {
        long long column = (long long)path.count - 1;
        id cell = [self itemAtRow:[path.lastObject longLongValue] inColumn:column];
        if (cell != nil)
            [cells addObject:cell];
    }
    state[NSBrowserSelectedCellsKey] = [cells copy];
    state[NSBrowserSelectedCellKey] = cells.firstObject;
    if (replacement.count != 0) {
        NSArray *components = [self _componentsForIndexPath:replacement.firstObject];
        if (components.count == [(NSArray *)replacement.firstObject count])
            state[NSBrowserPathKey] = [components componentsJoinedByString:self.pathSeparator];
    } else {
        [state removeObjectForKey:NSBrowserPathKey];
    }
    // Keep already-created matrices in sync without forcing lazy columns to
    // materialize. NSBrowser owns the matrix selection state, while the paths
    // above remain the canonical source for columns that are not visible yet.
    for (NSUInteger column = 0; column < _columns.count; column++) {
        NSMatrix *matrix = _columns[column][@"matrix"];
        if (matrix == nil)
            continue;
        NSIndexSet *indexes = [self selectionIndexesInColumn:(long long)column];
        NSUInteger row = [indexes firstIndex];
        if (row == NSNotFound)
            [matrix deselectAllCells];
        else
            [matrix selectCellAtRow:(NSInteger)row column:0];
        NSUInteger rowCount =
            (NSUInteger)[self numberOfRowsInColumn:(long long)column];
        for (NSUInteger cellRow = 0; cellRow < rowCount; cellRow++) {
            id cell = [matrix cellAtRow:(NSInteger)cellRow column:0];
            if ([cell respondsToSelector:@selector(setLoaded:)])
                [cell setLoaded:[indexes containsIndex:cellRow]];
        }
    }
    [self setNeedsDisplay:YES];
}

- (NSArray *)_componentsForIndexPath:(NSArray *)path
{
    NSMutableArray *components = [[NSMutableArray alloc] init];
    for (NSUInteger column = 0; column < path.count; column++) {
        long long row = [path[column] longLongValue];
        id item = [self itemAtRow:row inColumn:(long long)column];
        if (![item isKindOfClass:[NSString class]])
            break;
        [components addObject:item];
    }
    return components;
}

- (long long)lastColumn
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserLastColumnKey] longLongValue];
}
- (void)setLastColumn:(long long)column
{
    if (column < -1)
        column = -1;
    if (column >= SHRT_MAX)
        column = SHRT_MAX - 1;
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserLastColumnKey] = @(column);
    NSUInteger required = column < 0 ? 0 : (NSUInteger)column + 1;
    if (required > _columns.count)
        while (_columns.count < required)
            [_columns addObject:[NSMutableDictionary dictionary]];
    _numberOfVisibleColumns = (short)MIN(_columns.count,
        (NSUInteger)_maxVisibleColumns);
    [self validateVisibleColumns];
}
- (long long)numberOfVisibleColumns { return _numberOfVisibleColumns; }
- (long long)firstVisibleColumn { return _firstVisibleColumn; }
- (long long)lastVisibleColumn
{
    return _numberOfVisibleColumns == 0 ? -1 :
        (long long)_firstVisibleColumn + _numberOfVisibleColumns - 1;
}
- (long long)previewColumn
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserPreviewColumnKey] longLongValue];
}
- (void)setPreviewColumn:(long long)column
{
    if (column < -1 || (column >= 0 && (NSUInteger)column >= _columns.count))
        column = -1;
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserPreviewColumnKey] = @(column);
    [self setNeedsDisplay:YES];
}
- (double)titleHeight { return self.isTitled ? 18.0 : 0.0; }

- (unsigned long long)columnResizingType
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserColumnResizingTypeKey]
        unsignedLongLongValue];
}
- (void)setColumnResizingType:(unsigned long long)value
{
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserColumnResizingTypeKey] = @(value);
}
- (BOOL)prefersAllColumnUserResizing
{
    return _brflags.prefersAllColumnUserResizing;
}
- (void)setPrefersAllColumnUserResizing:(BOOL)value
{
    _brflags.prefersAllColumnUserResizing = value != NO;
}
- (double)rowHeight
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserRowHeightKey] doubleValue];
}
- (void)setRowHeight:(double)value
{
    if (!isfinite(value) || value < 0.0)
        value = 0.0;
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserRowHeightKey] = @(value);
}
- (NSString *)columnsAutosaveName
{
    return ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserAutosaveNameKey];
}
- (void)setColumnsAutosaveName:(NSString *)name
{
    if (name == nil)
        [(NSMutableDictionary *)_brAuxiliaryStorage
            removeObjectForKey:NSBrowserAutosaveNameKey];
    else
        ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserAutosaveNameKey] =
            [name copy];
}
- (BOOL)allowsTypeSelect
{
    return [((NSMutableDictionary *)_brAuxiliaryStorage)
        [NSBrowserAllowsTypeSelectKey] boolValue];
}
- (void)setAllowsTypeSelect:(BOOL)value
{
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserAllowsTypeSelectKey] = @(value);
}
- (NSColor *)backgroundColor
{
    return ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserBackgroundColorKey];
}
- (void)setBackgroundColor:(NSColor *)color
{
    if (color == nil)
        [(NSMutableDictionary *)_brAuxiliaryStorage
            removeObjectForKey:NSBrowserBackgroundColorKey];
    else
        ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserBackgroundColorKey] = color;
}

- (NSString *)path
{
    return ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserPathKey];
}

- (NSString *)pathToColumn:(long long)column
{
    if (column < 0 || (unsigned long long)column >= _columns.count)
        return nil;

    NSMutableArray<NSString *> *components = [[NSMutableArray alloc] init];
    NSArray *selection = self.selectionIndexPath;
    for (NSUInteger current = 0; current <= (NSUInteger)column; current++) {
        long long row = current < selection.count
            ? [selection[(NSUInteger)current] longLongValue] : -1;
        if (row < 0 || row >= [self numberOfRowsInColumn:(long long)current])
            return nil;
        id item = [self itemAtRow:row inColumn:(long long)current];
        NSString *component = [item isKindOfClass:[NSString class]] ? item : nil;
        if (component == nil)
            return nil;
        [components addObject:component];
    }
    return [components componentsJoinedByString:self.pathSeparator];
}
- (BOOL)setPath:(NSString *)path
{
    if (![path isKindOfClass:[NSString class]] ||
        self.pathSeparator.length == 0)
        return NO;
    NSArray<NSString *> *components =
        [path componentsSeparatedByString:self.pathSeparator];
    NSMutableArray *pathComponents = [[NSMutableArray alloc] init];
    NSMutableArray *selection = [[NSMutableArray alloc] init];

    // Resolve into temporary browser state, but keep the prior visible model
    // available for rollback if a delegate-backed component cannot be found.
    NSArray *oldColumns = [_columns copy];
    NSArray *oldTitles = [_titles copy];
    NSMutableDictionary *state = (NSMutableDictionary *)_brAuxiliaryStorage;
    NSDictionary *oldState = [state copy];
    short oldVisibleColumns = _numberOfVisibleColumns;
    short oldFirstVisibleColumn = _firstVisibleColumn;
    [_columns removeAllObjects];
    [_titles removeAllObjects];
    id item = nil;
    id<NSBrowserDelegate> delegate = self.delegate;
    for (NSString *component in components) {
        if (component.length == 0)
            continue;
        if (pathComponents.count >= SHRT_MAX)
            break;
        long long column = (long long)pathComponents.count;
        [self addColumnForItem:item];
        long long match = -1;
        for (long long row = 0; row < [self numberOfRowsInColumn:column]; row++) {
            id candidate = [self itemAtRow:row inColumn:column];
            if ([candidate isKindOfClass:[NSString class]] &&
                [candidate isEqualToString:component]) {
                match = row;
                item = candidate;
                break;
            }
        }
        if (match < 0) {
            if ([delegate respondsToSelector:@selector(browser:numberOfRowsInColumn:)]) {
                [_columns removeAllObjects];
                [_columns addObjectsFromArray:oldColumns];
                [_titles removeAllObjects];
                [_titles addObjectsFromArray:oldTitles];
                [state removeAllObjects];
                [state addEntriesFromDictionary:oldState];
                _numberOfVisibleColumns = oldVisibleColumns;
                _firstVisibleColumn = oldFirstVisibleColumn;
                return NO;
            }
            item = component;
            match = 0;
        }
        [pathComponents addObject:component];
        [selection addObject:@(match)];
    }
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserPathKey] =
        [pathComponents componentsJoinedByString:self.pathSeparator];
    self.selectionIndexPath = selection;
    [(NSMutableDictionary *)_brAuxiliaryStorage
        removeObjectForKey:NSBrowserSelectedCellKey];
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserSelectedCellsKey] = @[];
    self.lastColumn = (long long)pathComponents.count - 1;
    return YES;
}

- (NSString *)titleOfColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return nil;
    if ((NSUInteger)column < _titles.count &&
        [_titles[(NSUInteger)column] length] != 0)
        return _titles[(NSUInteger)column];
    id<NSBrowserDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(browser:titleOfColumn:)])
        return [delegate browser:self titleOfColumn:column];
    if (self.takesTitleFromPreviousColumn && column > 0)
        return [self titleOfColumn:column - 1];
    return nil;
}

- (void)setTitle:(NSString *)title ofColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return;
    while (_titles.count <= (NSUInteger)column)
        [_titles addObject:@""];
    _titles[(NSUInteger)column] = [title copy] ?: @"";
    [self setNeedsDisplay:YES];
}

- (double)columnWidthForColumnContentWidth:(double)width
{
    if (!isfinite(width) || width < 0.0)
        width = 0.0;
    return MAX((double)_minColumnWidth, width);
}

- (double)_standardWidthForColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return _columnSize.width;
    NSNumber *storedWidth = _columns[(NSUInteger)column][@"width"];
    return storedWidth == nil
        ? MAX((double)_minColumnWidth, _columnSize.width)
        : MAX((double)_minColumnWidth, storedWidth.doubleValue);
}

- (double)columnWidthForColumn:(long long)column
{
    double standardWidth = [self _standardWidthForColumn:column];
    id<NSBrowserDelegate> delegate = self.delegate;
    if (![delegate respondsToSelector:
            @selector(browser:columnWidthForColumn:)])
        return standardWidth;

    double proposedWidth = [delegate browser:self columnWidthForColumn:column];
    if (!isfinite(proposedWidth) || proposedWidth <= 0.0)
        return standardWidth;
    return MAX((double)_minColumnWidth, proposedWidth);
}

- (void)addColumn
{
    [_columns addObject:[NSMutableDictionary dictionary]];
    _numberOfVisibleColumns = (short)MIN(_columns.count,
        (NSUInteger)_maxVisibleColumns);
    [self validateVisibleColumns];
}
- (void)addColumnForItem:(id)item
{
    [self addColumn];
    long long column = (long long)_columns.count - 1;
    NSMutableDictionary *state = [_columns lastObject];
    state[NSBrowserColumnParentKey] = item ?: [NSNull null];
    state[@"items"] = @[];
    id<NSBrowserDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(browser:numberOfRowsInColumn:)]) {
        // Mark the column before invoking user code: delegates may reenter the
        // browser and request the same column while its contents are loading.
        state[NSBrowserColumnLoadingKey] = @YES;
        long long count = [delegate browser:self numberOfRowsInColumn:column];
        if (count < 0)
            count = 0;
        if (count > INT_MAX)
            count = INT_MAX;
        NSMutableArray *items = [[NSMutableArray alloc] initWithCapacity:(NSUInteger)count];
        for (long long row = 0; row < count; row++) {
            id child = nil;
            if ([delegate respondsToSelector:@selector(browser:child:ofItem:)])
                child = [delegate browser:self child:row ofItem:item];
            [items addObject:child ?: [NSNull null]];
        }
        // A callback can mutate the browser's columns. Only publish into the
        // original state object if it still belongs to this column.
        if ((NSUInteger)column < _columns.count &&
            _columns[(NSUInteger)column] == state) {
            state[@"items"] = items;
            [state removeObjectForKey:NSBrowserColumnLoadingKey];
        }
    }
}

- (long long)numberOfRowsInColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return 0;
    return (long long)[_columns[(NSUInteger)column][@"items"] count];
}

- (id)itemAtRow:(long long)row inColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count ||
        row < 0 || row >= [self numberOfRowsInColumn:column])
        return nil;
    id item = _columns[(NSUInteger)column][@"items"][(NSUInteger)row];
    return item == [NSNull null] ? nil : item;
}

- (BOOL)isLeafItem:(id)item
{
    if (item == nil)
        return YES;
    id<NSBrowserDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(browser:isLeafItem:)])
        return [delegate browser:self isLeafItem:item];

    // A loaded parent link is authoritative when available. Otherwise ask the
    // row-count delegate for the prospective child column without materializing
    // a column; this avoids mutating visible state during a leaf query.
    id parent = nil;
    long long parentColumn = -1;
    for (NSUInteger column = 0; column < _columns.count; column++) {
        NSDictionary *columnState = _columns[column];
        NSArray *items = columnState[@"items"];
        for (NSUInteger row = 0; row < items.count; row++) {
            if (items[row] == item) {
                parent = columnState[NSBrowserColumnParentKey];
                if (parent == [NSNull null])
                    parent = nil;
                parentColumn = (long long)column;
                break;
            }
        }
        if (parentColumn >= 0)
            break;
    }
    if (parentColumn < 0)
        parentColumn = _columns.count == 0 ? -1 : (long long)_columns.count - 1;
    if (parentColumn >= LLONG_MAX - 1)
        return NO;
    long long childColumn = parentColumn + 1;
    if (childColumn >= 0 &&
        [delegate respondsToSelector:@selector(browser:numberOfRowsInColumn:)]) {
        long long count = [delegate browser:self numberOfRowsInColumn:childColumn];
        return count <= 0;
    }
    return NO;
}

- (id)preparedCellAtRow:(long long)row inColumn:(long long)column
{
    // Validate before consulting the delegate so malformed coordinates never
    // escape through the display callback.
    id cell = [self itemAtRow:row inColumn:column];
    if (cell == nil)
        return nil;
    id<NSBrowserDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(browser:willDisplayCell:atRow:column:)])
        [delegate browser:self willDisplayCell:cell atRow:row column:column];
    return cell;
}

- (long long)selectedRowInColumn:(long long)column
{
    NSArray *path = self.selectionIndexPath;
    if (column < 0 || (NSUInteger)column >= path.count)
        return -1;
    return [path[(NSUInteger)column] longLongValue];
}

- (void)selectRow:(long long)row inColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return;
    long long rowCount = [self numberOfRowsInColumn:column];
    if (row < 0 || row >= rowCount) {
        if (self.allowsEmptySelection)
            self.selectionIndexPaths = @[];
        return;
    }
    id<NSBrowserDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(browser:shouldSelectRow:inColumn:)] &&
        ![delegate browser:self shouldSelectRow:row inColumn:column])
        return;
    NSMutableArray *path = [[NSMutableArray alloc] init];
    NSArray *oldPath = self.selectionIndexPath;
    for (long long index = 0; index < column; index++) {
        if ((NSUInteger)index < oldPath.count)
            [path addObject:oldPath[(NSUInteger)index]];
        else
            [path addObject:@0];
    }
    [path addObject:@(row)];
    NSMutableArray *paths = self.allowsMultipleSelection
        ? [self.selectionIndexPaths mutableCopy] : [[NSMutableArray alloc] init];
    NSArray *newPath = [path copy];
    [paths removeObject:newPath];
    [paths insertObject:newPath atIndex:0];
    self.selectionIndexPaths = paths;
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserSelectedColumnKey] = @(column);
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserSelectedCellKey] =
        [self itemAtRow:row inColumn:column];
    NSMutableArray *selectedCells = [[NSMutableArray alloc] init];
    for (NSArray *selectedPath in self.selectionIndexPaths) {
        long long selectedColumn = (long long)selectedPath.count - 1;
        id selected = [self itemAtRow:[selectedPath.lastObject longLongValue]
                            inColumn:selectedColumn];
        if (selected != nil)
            [selectedCells addObject:selected];
    }
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserSelectedCellsKey] =
        [selectedCells copy];
    if ([delegate respondsToSelector:@selector(browser:selectRow:inColumn:)])
        [delegate browser:self selectRow:row inColumn:column];
    while (_columns.count > (NSUInteger)column + 1)
        [_columns removeLastObject];
    [self setLastColumn:column];
    if (![self isLeafItem:[self itemAtRow:row inColumn:column]])
        [self addColumnForItem:[self itemAtRow:row inColumn:column]];
    NSMatrix *matrix = _columns[(NSUInteger)column][@"matrix"];
    if (matrix != nil)
        [matrix selectCellAtRow:row column:0];
    [self setNeedsDisplay:YES];
}

- (NSIndexSet *)selectionIndexesInColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return [NSIndexSet indexSet];
    NSMutableIndexSet *indexes = [[NSMutableIndexSet alloc] init];
    for (NSArray *path in self.selectionIndexPaths) {
        if ((NSUInteger)column < path.count)
            [indexes addIndex:(NSUInteger)[path[(NSUInteger)column] unsignedLongLongValue]];
    }
    return [indexes copy];
}

- (void)selectRowIndexes:(NSIndexSet *)indexes inColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count || indexes == nil)
        return;
    NSMutableArray *paths = [[NSMutableArray alloc] init];
    NSUInteger row = [indexes firstIndex];
    while (row != NSNotFound) {
        if (row >= (NSUInteger)[self numberOfRowsInColumn:column])
            break;
        id<NSBrowserDelegate> delegate = self.delegate;
        if ([delegate respondsToSelector:@selector(browser:shouldSelectRow:inColumn:)] &&
            ![delegate browser:self shouldSelectRow:(long long)row inColumn:column]) {
            row = [indexes indexGreaterThanIndex:row];
            continue;
        }
        NSMutableArray *path = [[NSMutableArray alloc] init];
        NSArray *current = self.selectionIndexPath;
        for (long long prefix = 0; prefix < column; prefix++)
            [path addObject:(NSUInteger)prefix < current.count
                ? current[(NSUInteger)prefix] : @0];
        [path addObject:@(row)];
        [paths addObject:[path copy]];
        row = [indexes indexGreaterThanIndex:row];
    }
    if (self.allowsMultipleSelection)
        self.selectionIndexPaths = paths;
    else
        self.selectionIndexPath = paths.firstObject;
    id<NSBrowserDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(browser:selectRow:inColumn:)]) {
        for (NSArray *path in self.selectionIndexPaths) {
            if ((NSUInteger)column < path.count)
                [delegate browser:self
                        selectRow:[path[(NSUInteger)column] longLongValue]
                         inColumn:column];
        }
    }
    [self setNeedsDisplay:YES];
}

- (id)selectedCellInColumn:(long long)column
{
    long long row = [self selectedRowInColumn:column];
    return row < 0 ? nil : [self itemAtRow:row inColumn:column];
}

- (void)reloadColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return;

    NSMutableDictionary *columnState = _columns[(NSUInteger)column];
    if ([columnState[NSBrowserColumnLoadingKey] boolValue])
        return;
    id parent = columnState[NSBrowserColumnParentKey];
    if (parent == [NSNull null])
        parent = nil;

    NSMutableArray *items = [[NSMutableArray alloc] init];
    id<NSBrowserDelegate> delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(browser:numberOfRowsInColumn:)]) {
        columnState[NSBrowserColumnLoadingKey] = @YES;
        long long count = [delegate browser:self numberOfRowsInColumn:column];
        if (count < 0)
            count = 0;
        if (count > INT_MAX)
            count = INT_MAX;
        for (long long row = 0; row < count; row++) {
            id child = [delegate respondsToSelector:@selector(browser:child:ofItem:)]
                ? [delegate browser:self child:row ofItem:parent] : nil;
            [items addObject:child ?: [NSNull null]];
        }
    }
    if ((NSUInteger)column >= _columns.count ||
        _columns[(NSUInteger)column] != columnState)
        return;
    columnState[@"items"] = items;
    [columnState removeObjectForKey:NSBrowserColumnLoadingKey];
    NSMatrix *matrix = columnState[@"matrix"];
    if (matrix != nil) {
        [columnState removeObjectForKey:@"matrix"];
    }

    NSArray *oldPaths = self.selectionIndexPaths;
    NSMutableArray *validPaths = [[NSMutableArray alloc] init];
    BOOL invalidatedSelectedBranch = NO;
    for (NSArray *path in oldPaths) {
        if (path.count <= (NSUInteger)column) {
            [validPaths addObject:path];
            continue;
        }
        long long selectedRow = [path[(NSUInteger)column] longLongValue];
        if (selectedRow < 0 || selectedRow >= (long long)items.count) {
            invalidatedSelectedBranch = YES;
            continue;
        }
        [validPaths addObject:path];
    }
    self.selectionIndexPaths = validPaths;

    // Selections below the reloaded column refer to the previous branch; do
    // not leave those stale paths pointing into a now-unloaded descendant.
    if (invalidatedSelectedBranch) {
        NSMutableArray *remainingPaths = [[NSMutableArray alloc] init];
        for (NSArray *path in self.selectionIndexPaths) {
            if (path.count <= (NSUInteger)column + 1)
                [remainingPaths addObject:path];
        }
        self.selectionIndexPaths = remainingPaths;
        while (_columns.count > (NSUInteger)column + 1)
            [_columns removeLastObject];
        [self setLastColumn:(long long)_columns.count - 1];
    }

    NSMutableArray *selectedCells = [[NSMutableArray alloc] init];
    for (NSArray *path in self.selectionIndexPaths) {
        long long selectedColumn = (long long)path.count - 1;
        id selected = [self itemAtRow:[path.lastObject longLongValue]
                            inColumn:selectedColumn];
        if (selected != nil)
            [selectedCells addObject:selected];
    }
    NSMutableDictionary *state = (NSMutableDictionary *)_brAuxiliaryStorage;
    state[NSBrowserSelectedCellsKey] = [selectedCells copy];
    state[NSBrowserSelectedCellKey] = selectedCells.firstObject;
    if (self.selectionIndexPath == nil) {
        [state removeObjectForKey:NSBrowserPathKey];
    } else {
        NSArray *components = [self _componentsForIndexPath:self.selectionIndexPath];
        state[NSBrowserPathKey] = [components componentsJoinedByString:self.pathSeparator];
    }
    [self setNeedsDisplay:YES];
}

- (void)setWidth:(double)width ofColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return;
    if (!isfinite(width) || width < 0.0)
        width = 0.0;
    // AppKit's public width setter rounds upward and honors the minimum width.
    width = MAX((double)_minColumnWidth, ceil(width) + 1.0);
    _columns[(NSUInteger)column][@"width"] = @(width);
    _columnSize.width = width;
    [self setNeedsDisplay:YES];
}

- (double)widthOfColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return _columnSize.width;
    NSNumber *width = _columns[(NSUInteger)column][@"width"];
    return width == nil ? 0.0 : width.doubleValue;
}

- (void)validateVisibleColumns
{
    if (_firstVisibleColumn < 0)
        _firstVisibleColumn = 0;
    if (_numberOfVisibleColumns < 0)
        _numberOfVisibleColumns = 0;
    if (_numberOfVisibleColumns > _maxVisibleColumns)
        _numberOfVisibleColumns = _maxVisibleColumns;
    if ((NSUInteger)_firstVisibleColumn > _columns.count)
        _firstVisibleColumn = (short)_columns.count;
    NSUInteger maxFirst = _columns.count > (NSUInteger)_numberOfVisibleColumns
        ? _columns.count - (NSUInteger)_numberOfVisibleColumns : 0;
    if ((NSUInteger)_firstVisibleColumn > maxFirst)
        _firstVisibleColumn = (short)MIN(maxFirst, (NSUInteger)SHRT_MAX);
    id<NSBrowserDelegate> delegate = self.delegate;
    if (![delegate respondsToSelector:@selector(browser:isColumnValid:)])
        goto updateCount;

    long long column = _firstVisibleColumn;
    long long endColumn = (long long)_firstVisibleColumn +
        (long long)_numberOfVisibleColumns;
    while (column < endColumn) {
        if (![delegate browser:self isColumnValid:column]) {
            if ((NSUInteger)column < _columns.count)
                [_columns removeObjectAtIndex:(NSUInteger)column];
            if ((NSUInteger)column < _titles.count)
                [_titles removeObjectAtIndex:(NSUInteger)column];
            endColumn--;
            if ((NSUInteger)_firstVisibleColumn >= _columns.count &&
                _firstVisibleColumn > 0)
                _firstVisibleColumn--;
            continue;
        }
        column++;
    }
updateCount:
    _numberOfVisibleColumns = (short)MIN((NSUInteger)_numberOfVisibleColumns,
        _columns.count > (NSUInteger)_firstVisibleColumn
            ? _columns.count - (NSUInteger)_firstVisibleColumn : 0);
}

- (void)scrollColumnsLeftBy:(long long)columns
{
    if (columns <= 0 || _firstVisibleColumn <= 0)
        return;
    long long first = (long long)_firstVisibleColumn - columns;
    _firstVisibleColumn = (short)MAX(0, first);
    [self validateVisibleColumns];
    [self setNeedsDisplay:YES];
}

- (void)scrollColumnsRightBy:(long long)columns
{
    if (columns <= 0 || _columns.count == 0)
        return;
    long long maxFirst = (long long)_columns.count - _numberOfVisibleColumns;
    if (maxFirst < 0)
        maxFirst = 0;
    long long remaining = maxFirst - (long long)_firstVisibleColumn;
    long long first = columns >= remaining ? maxFirst :
        (long long)_firstVisibleColumn + columns;
    _firstVisibleColumn = (short)MIN(first, maxFirst);
    [self validateVisibleColumns];
    [self setNeedsDisplay:YES];
}
- (id)matrixInColumn:(long long)column
{
    if (column < 0 || (NSUInteger)column >= _columns.count)
        return nil;
    NSMutableDictionary *columnState = _columns[(NSUInteger)column];
    id matrix = columnState[@"matrix"];
    if (matrix != nil)
        return matrix;
    Class cellClass = self.cellPrototype != nil
        ? [self.cellPrototype class] : [NSBrowserCell class];
    NSMatrix *created = [[NSMatrix alloc]
        initWithFrame:NSMakeRect(0.0, 0.0, [self columnWidthForColumn:column],
                                 MAX(0.0, self.rowHeight *
                                     [self numberOfRowsInColumn:column]))
                  mode:NSListModeMatrix cellClass:cellClass
         numberOfRows:[self numberOfRowsInColumn:column] numberOfColumns:1];
    [created setAllowsEmptySelection:self.allowsEmptySelection];
    for (long long row = 0; row < [self numberOfRowsInColumn:column]; row++) {
        id item = [self preparedCellAtRow:row inColumn:column];
        id cell = [created cellAtRow:row column:0];
        if ([cell respondsToSelector:@selector(setObjectValue:)])
            [cell setObjectValue:item];
        if ([cell respondsToSelector:@selector(setLeaf:)])
            [cell setLeaf:[self isLeafItem:item]];
        if ([cell respondsToSelector:@selector(setLoaded:)])
            [cell setLoaded:[self selectedRowInColumn:column] == row];
    }
    long long selected = [self selectedRowInColumn:column];
    if (selected >= 0)
        [created selectCellAtRow:selected column:0];
    columnState[@"matrix"] = created;
    return created;
}

- (void)doClick:(id)sender
{
    (void)sender;
    if (self.action != NULL)
        [self sendAction:self.action to:self.target];
}

- (void)doDoubleClick:(id)sender
{
    (void)sender;
    SEL action = self.doubleAction;
    if (action == NULL)
        action = self.action;
    if (action != NULL)
        [self sendAction:action to:self.target];
}

- (void)mouseDown:(id)event
{
    if (event == nil || !self.isEnabled)
        return;
    NSPoint point = [(NSEvent *)event locationInWindow];
    if ([self respondsToSelector:@selector(convertPoint:fromView:)])
        point = [self convertPoint:point fromView:nil];
    double x = point.x;
    long long column = _firstVisibleColumn;
    while (column <= self.lastVisibleColumn) {
        double width = [self columnWidthForColumn:column];
        if (x >= 0.0 && x < width)
            break;
        x -= width;
        column++;
    }
    if (column > self.lastVisibleColumn || self.rowHeight <= 0.0)
        return;
    double y = point.y - (self.isTitled ? self.titleHeight : 0.0);
    long long row = (long long)floor(y / self.rowHeight);
    if (row < 0 || row >= [self numberOfRowsInColumn:column])
        return;

    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserClickedColumnKey] = @(column);
    ((NSMutableDictionary *)_brAuxiliaryStorage)[NSBrowserClickedRowKey] = @(row);
    [self selectRow:row inColumn:column];
    if ([(NSEvent *)event clickCount] > 1)
        [self doDoubleClick:self];
    else
        [self doClick:self];
}

- (void)keyDown:(id)event
{
    NSString *characters = [(NSEvent *)event charactersIgnoringModifiers];
    unichar key = characters.length == 0 ? 0 : [characters characterAtIndex:0];
    long long column = self.selectedColumn;
    long long row = column < 0 ? -1 : [self selectedRowInColumn:column];
    if (key == 0xF702) {
        if (column > 0) {
            column--;
            row = [self selectedRowInColumn:column];
            if (row >= 0)
                [self selectRow:row inColumn:column];
        }
        return;
    }
    if (key == 0xF703) {
        if (column >= 0 && row >= 0 && ![self isLeafItem:
                [self itemAtRow:row inColumn:column]]) {
            if ((NSUInteger)(column + 1) >= _columns.count)
                [self addColumnForItem:[self itemAtRow:row inColumn:column]];
            [self scrollColumnsRightBy:MAX(0, column + 1 - self.lastVisibleColumn)];
            if ([self numberOfRowsInColumn:column + 1] > 0)
                [self selectRow:0 inColumn:column + 1];
        }
        return;
    }
    if (key == 0xF700 || key == 0xF701) {
        if (column < 0 || [self numberOfRowsInColumn:column] == 0)
            return;
        long long next = row + (key == 0xF700 ? -1 : 1);
        if (next < 0) next = 0;
        if (next >= [self numberOfRowsInColumn:column])
            next = [self numberOfRowsInColumn:column] - 1;
        [self selectRow:next inColumn:column];
        if (self.sendsActionOnArrowKeys)
            [self doClick:self];
        return;
    }
    [super keyDown:event];
}
@end
