// SPDX-License-Identifier: MIT
#import <AppKit/NSGridView.h>
// Local copies of the layout-attribute identifiers used by the grid
// constraint mirror; avoid pulling NSStackView's NSClipView include here.
enum {
    PearsGridLayoutAttributeBottom = 4,
    PearsGridLayoutAttributeLeading = 5,
    PearsGridLayoutAttributeWidth = 7,
    PearsGridLayoutAttributeHeight = 8
};
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMapTable.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>
#import <stdlib.h>

@interface NSView (PearsGridSubviewRemoval)
- (void)willRemoveSubview:(NSView *)subview;
@end

@interface PearsGridEmptyCell : NSObject
@end
@implementation PearsGridEmptyCell
@end

static id PearsGridEmptyCellValue(void)
{
    static PearsGridEmptyCell *empty;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ empty = [[PearsGridEmptyCell alloc] init]; });
    return empty;
}

static char PearsGridGeneratedConstraintsKey;

static BOOL PearsGridConstraintEngineAvailable(Class constraintClass);

static void PearsGridSetConstraintsActive(NSArray *constraints, BOOL active)
{
    if (constraints.count == 0)
        return;
    Class constraintClass = NSClassFromString(@"NSLayoutConstraint");
    SEL selector = NSSelectorFromString(active ? @"activateConstraints:" :
                                                @"deactivateConstraints:");
    if (!PearsGridConstraintEngineAvailable(constraintClass) ||
        ![constraintClass respondsToSelector:selector])
        return;
    NSMutableArray *validConstraints = [[NSMutableArray alloc] init];
    for (id constraint in constraints)
        if ([constraint isKindOfClass:constraintClass])
            [validConstraints addObject:constraint];
    if (validConstraints.count != 0)
        ((void (*)(id, SEL, id))objc_msgSend)(constraintClass, selector,
                                               validConstraints);
}

static void PearsGridDeactivateGeneratedConstraints(NSGridView *grid)
{
    NSArray *constraints = objc_getAssociatedObject(
        grid, &PearsGridGeneratedConstraintsKey);
    PearsGridSetConstraintsActive(constraints, NO);
    objc_setAssociatedObject(grid, &PearsGridGeneratedConstraintsKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@interface NSGridView ()
- (void)_layoutGrid;
- (void)_dimensionDidChange;
- (void)_unmergeCellsInRect:(NSRect)rect;
- (void)_setCell:(NSGridCell *)cell forContentView:(NSView *)view;
- (signed char)_expandMergeBounds:(NSRect *)bounds ifNeededForCell:(NSGridCell *)cell;
- (signed char)_expandMergeBounds:(NSRect *)bounds ifNeededForRow:(NSGridRow *)row;
- (signed char)_expandMergeBounds:(NSRect *)bounds ifNeededForColumnAtIndex:(long long)index;
@end

@interface NSGridCell ()
- (NSRect)_findMergeBounds;
- (NSGridCell *)_findMergeTail;
- (NSGridCell *)_headOfMergedCell;
- (void)set_headOfMergedCell:(NSGridCell *)cell;
- (void)_removedFromGridView;
@end

static NSGridCell *PearsGridMergeHead(NSGridCell *cell)
{
    return cell->_headOfMergedCell;
}

static BOOL PearsGridCellBelongsToMerge(NSGridCell *cell, NSGridCell *head)
{
    return cell == head || PearsGridMergeHead(cell) == head;
}

static BOOL PearsGridConstraintEngineAvailable(Class constraintClass)
{
    return constraintClass != Nil &&
        [constraintClass respondsToSelector:NSSelectorFromString(
            @"activateConstraints:")] &&
        [constraintClass respondsToSelector:NSSelectorFromString(
            @"deactivateConstraints:")];
}

@implementation NSGridCell
- (void)dealloc
{
    if (_row.gridView == nil)
        PearsGridSetConstraintsActive(_customPlacementConstraints, NO);
}
- (NSView *)contentView { return _contentView; }
- (NSGridRow *)row { return _row; }
- (NSGridColumn *)column { return _column; }
- (long long)xPlacement { return _xPlacement; }
- (void)setXPlacement:(long long)value
{
    if (_xPlacement == value)
        return;
    _xPlacement = value;
    [_row.gridView _dimensionDidChange];
}
- (long long)yPlacement { return _yPlacement; }
- (void)setYPlacement:(long long)value
{
    if (_yPlacement == value)
        return;
    _yPlacement = value;
    [_row.gridView _dimensionDidChange];
}
- (long long)rowAlignment { return _rowAlignment; }
- (void)setRowAlignment:(long long)value
{
    if (_rowAlignment == value)
        return;
    _rowAlignment = value;
    [_row.gridView _dimensionDidChange];
}
- (NSArray *)customPlacementConstraints { return _customPlacementConstraints; }
- (void)setCustomPlacementConstraints:(NSArray *)constraints
{
    NSArray *copy = [constraints copy];
    if (_customPlacementConstraints == copy ||
        [_customPlacementConstraints isEqualToArray:copy ?: @[]])
        return;
    PearsGridSetConstraintsActive(_customPlacementConstraints, NO);
    _customPlacementConstraints = copy;
    if (_row.gridView != nil)
        PearsGridSetConstraintsActive(_customPlacementConstraints, YES);
    [_row.gridView _dimensionDidChange];
}
- (signed char)_isMerged { return _headOfMergedCell != nil; }
- (signed char)_isMergeHead { return _headOfMergedCell == self; }
- (NSGridCell *)_headOfMergedCell { return _headOfMergedCell; }
- (long long)_effectiveXPlacement
{
    NSGridCell *head = _headOfMergedCell;
    return head != nil && head != self ? head.xPlacement : _xPlacement;
}
- (long long)_effectiveYPlacement
{
    NSGridCell *head = _headOfMergedCell;
    return head != nil && head != self ? head.yPlacement : _yPlacement;
}
- (long long)_effectiveAlignment
{
    NSGridCell *head = _headOfMergedCell;
    return head != nil && head != self ? head.rowAlignment : _rowAlignment;
}
- (void)set_headOfMergedCell:(NSGridCell *)cell
{
    if (cell == _headOfMergedCell)
        return;
    NSGridView *grid = _row.gridView;
    if (cell == nil && _headOfMergedCell == self) {
        [self _removedFromGridView];
        [grid _dimensionDidChange];
        return;
    }
    if (cell != nil && cell != self &&
        (grid == nil || cell.row.gridView != grid ||
         (cell->_headOfMergedCell != nil && cell->_headOfMergedCell != cell)))
        return;
    if (_headOfMergedCell == self)
        [self _removedFromGridView];
    if (cell != nil && cell != self && cell->_headOfMergedCell == nil)
        cell->_headOfMergedCell = cell;
    _headOfMergedCell = cell;
    if (cell != nil && cell != self && _contentView != nil) {
        [_contentView removeFromSuperview];
        _contentView = nil;
    }
    [grid _dimensionDidChange];
}
- (NSRect)_findMergeBounds
{
    NSGridCell *head = _headOfMergedCell ?: self;
    if (head != self)
        return [head _findMergeBounds];

    NSGridView *grid = _row.gridView;
    long long firstRow = [grid indexOfRow:_row];
    long long firstColumn = [grid indexOfColumn:_column];
    if (grid == nil || firstRow < 0 || firstColumn < 0)
        return NSZeroRect;

    long long lastColumn = firstColumn;
    while (lastColumn + 1 < grid.numberOfColumns) {
        NSGridCell *next = [grid cellAtColumnIndex:lastColumn + 1
                                             rowIndex:firstRow];
        if (![next isKindOfClass:[NSGridCell class]] ||
            !PearsGridCellBelongsToMerge(next, self))
            break;
        lastColumn++;
    }

    long long lastRow = firstRow;
    while (lastRow + 1 < grid.numberOfRows) {
        BOOL completeRow = YES;
        for (long long column = firstColumn; column <= lastColumn; column++) {
            NSGridCell *candidate = [grid cellAtColumnIndex:column
                                                   rowIndex:lastRow + 1];
            if (![candidate isKindOfClass:[NSGridCell class]] ||
                !PearsGridCellBelongsToMerge(candidate, self)) {
                completeRow = NO;
                break;
            }
        }
        if (!completeRow)
            break;
        lastRow++;
    }
    return NSMakeRect((double)firstColumn, (double)firstRow,
                      (double)(lastColumn - firstColumn + 1),
                      (double)(lastRow - firstRow + 1));
}
- (NSGridCell *)_findMergeTail
{
    NSRect bounds = [self _findMergeBounds];
    long long column = (long long)NSMaxX(bounds) - 1;
    long long row = (long long)NSMaxY(bounds) - 1;
    NSGridCell *tail = [_row.gridView cellAtColumnIndex:column rowIndex:row];
    return [tail isKindOfClass:[NSGridCell class]] ? tail : self;
}
- (void)_removedFromGridView
{
    PearsGridSetConstraintsActive(_customPlacementConstraints, NO);
    NSGridCell *head = _headOfMergedCell;
    NSGridView *grid = _row.gridView;
    if (head == self && grid != nil) {
        for (long long rowIndex = 0; rowIndex < grid.numberOfRows; rowIndex++) {
            NSGridRow *row = [grid rowAtIndex:rowIndex];
            for (long long columnIndex = 0; columnIndex < row.numberOfCells;
                 columnIndex++) {
                id candidate = [row cellAtIndex:columnIndex];
                if ([candidate isKindOfClass:[NSGridCell class]] &&
                    candidate != self &&
                    ((NSGridCell *)candidate)->_headOfMergedCell == self)
                    ((NSGridCell *)candidate)->_headOfMergedCell = nil;
            }
        }
    }
    _headOfMergedCell = nil;
}
@end

@implementation NSGridRow
- (instancetype)init { if ((self = [super init])) _cells = [[NSMutableArray alloc] init]; return self; }
- (NSGridView *)gridView { return _owningGridView; }
- (long long)numberOfCells { return (long long)[_cells count]; }
- (long long)yPlacement { return _yPlacement; }
- (void)setYPlacement:(long long)v
{
    if (_yPlacement == v)
        return;
    _yPlacement = v;
    [_owningGridView _dimensionDidChange];
}
- (long long)rowAlignment { return _rowAlignment; }
- (void)setRowAlignment:(long long)v
{
    if (_rowAlignment == v)
        return;
    _rowAlignment = v;
    [_owningGridView _dimensionDidChange];
}
- (double)height { return _height; }
- (void)setHeight:(double)v { if (isfinite(v) && v >= 0) { _height = v; [_owningGridView _dimensionDidChange]; } }
- (double)topPadding { return _topPadding; }
- (void)setTopPadding:(double)v { if (isfinite(v) && v >= 0) { _topPadding = v; [_owningGridView _dimensionDidChange]; } }
- (double)bottomPadding { return _bottomPadding; }
- (void)setBottomPadding:(double)v { if (isfinite(v) && v >= 0) { _bottomPadding = v; [_owningGridView _dimensionDidChange]; } }
- (signed char)isHidden { return _hidden; }
- (void)setHidden:(signed char)value { _hidden = value != 0; [_owningGridView _dimensionDidChange]; }
- (NSGridCell *)cellAtIndex:(long long)i { return i >= 0 && i < (long long)_cells.count ? _cells[(NSUInteger)i] : nil; }
@end

@implementation NSGridColumn
- (instancetype)init { if ((self = [super init])) _cells = [[NSMutableArray alloc] init]; return self; }
- (NSGridView *)gridView { return _owningGridView; }
- (long long)numberOfCells { return (long long)[_cells count]; }
- (long long)xPlacement { return _xPlacement; }
- (void)setXPlacement:(long long)v
{
    if (_xPlacement == v)
        return;
    _xPlacement = v;
    [_owningGridView _dimensionDidChange];
}
- (double)width { return _width; }
- (void)setWidth:(double)v { if (isfinite(v) && v >= 0) { _width = v; [_owningGridView _dimensionDidChange]; } }
- (double)leadingPadding { return _leadingPadding; }
- (void)setLeadingPadding:(double)v { if (isfinite(v) && v >= 0) { _leadingPadding = v; [_owningGridView _dimensionDidChange]; } }
- (double)trailingPadding { return _trailingPadding; }
- (void)setTrailingPadding:(double)v { if (isfinite(v) && v >= 0) { _trailingPadding = v; [_owningGridView _dimensionDidChange]; } }
- (signed char)isHidden { return _hidden; }
- (void)setHidden:(signed char)value { _hidden = value != 0; [_owningGridView _dimensionDidChange]; }
- (NSGridCell *)cellAtIndex:(long long)i { return i >= 0 && i < (long long)_cells.count ? _cells[(NSUInteger)i] : nil; }
@end

@implementation NSGridView
- (void)dealloc
{
    PearsGridDeactivateGeneratedConstraints(self);
}

- (instancetype)initWithFrame:(NSRect)frame
{
    if ((self = [super initWithFrame:frame])) {
        _columns = [[NSMutableArray alloc] init];
        _rows = [[NSMutableArray alloc] init];
        _cellTable = [NSMapTable weakToStrongObjectsMapTable];
    }
    return self;
}
+ (instancetype)gridViewWithNumberOfColumns:(long long)columns rows:(long long)rows
{
    if (columns < 0 || rows < 0) return nil;
    NSGridView *grid = [[self alloc] initWithFrame:NSZeroRect];
    for (long long r = 0; r < rows; r++) [grid addRowWithViews:@[]];
    while (grid.numberOfColumns < columns) [grid addColumnWithViews:@[]];
    return grid;
}
+ (instancetype)gridViewWithViews:(NSArray<NSArray<NSView *> *> *)views
{
    NSUInteger width = 0;
    for (NSArray *line in views) if (line.count > width) width = line.count;
    NSGridView *grid = [self gridViewWithNumberOfColumns:(long long)width rows:(long long)views.count];
    [views enumerateObjectsUsingBlock:^(NSArray *line, NSUInteger rowIndex, BOOL *stop) {
        (void)stop;
        [line enumerateObjectsUsingBlock:^(NSView *view, NSUInteger columnIndex, BOOL *innerStop) {
            (void)innerStop;
            if (view != PearsGridEmptyCellValue())
                [grid _placeView:view row:(long long)rowIndex column:(long long)columnIndex];
        }];
    }];
    return grid;
}
- (void)_placeView:(NSView *)view row:(long long)r column:(long long)c
{
    if (r < 0 || c < 0 || r >= self.numberOfRows || c >= self.numberOfColumns || !view) return;
    NSGridCell *existing = [self cellForView:view];
    if (existing != nil)
        return;
    NSGridCell *cell = [[NSGridCell alloc] init];
    cell->_contentView = view; cell->_xPlacement = c; cell->_yPlacement = r;
    NSGridRow *row = _rows[(NSUInteger)r]; NSGridColumn *col = _columns[(NSUInteger)c];
    cell->_row = row; cell->_column = col;
    row->_owningGridView = self; col->_owningGridView = self;
    while (row->_cells.count < (NSUInteger)self.numberOfColumns)
        [row->_cells addObject:PearsGridEmptyCellValue()];
    while (col->_cells.count < (NSUInteger)self.numberOfRows)
        [col->_cells addObject:PearsGridEmptyCellValue()];
    row->_cells[(NSUInteger)c] = cell; col->_cells[(NSUInteger)r] = cell;
    [self addSubview:view];
    [self _setCell:cell forContentView:view];
    [self _layoutGrid];
}
- (long long)numberOfRows { return (long long)_rows.count; }
- (long long)numberOfColumns { return (long long)_columns.count; }
- (long long)xPlacement { return _xPlacement; }
- (void)setXPlacement:(long long)v
{
    if (_xPlacement == v)
        return;
    _xPlacement = v;
    [self _dimensionDidChange];
}
- (long long)yPlacement { return _yPlacement; }
- (void)setYPlacement:(long long)v
{
    if (_yPlacement == v)
        return;
    _yPlacement = v;
    [self _dimensionDidChange];
}
- (long long)rowAlignment { return _rowAlignment; }
- (void)setRowAlignment:(long long)v { _rowAlignment = v; [self _layoutGrid]; }
- (double)rowSpacing { return _rowSpacing; }
- (void)setRowSpacing:(double)v { if (isfinite(v) && v >= 0) { _rowSpacing = v; [self _layoutGrid]; } }
- (double)columnSpacing { return _colSpacing; }
- (void)setColumnSpacing:(double)v { if (isfinite(v) && v >= 0) { _colSpacing = v; [self _layoutGrid]; } }
- (NSGridRow *)rowAtIndex:(long long)i { return i >= 0 && i < self.numberOfRows ? _rows[(NSUInteger)i] : nil; }
- (NSGridColumn *)columnAtIndex:(long long)i { return i >= 0 && i < self.numberOfColumns ? _columns[(NSUInteger)i] : nil; }
- (NSGridCell *)cellAtColumnIndex:(long long)c rowIndex:(long long)r
{
    // Validate both dimensions before asking the row for a cell. Besides
    // avoiding an invalid row message, this keeps the public lookup's
    // out-of-range behavior independent of a row's backing-array shape.
    if (c < 0 || r < 0 || c >= self.numberOfColumns ||
        r >= self.numberOfRows)
        return nil;
    NSGridRow *row = _rows[(NSUInteger)r];
    return [row cellAtIndex:c];
}
- (NSGridCell *)cellForView:(NSView *)view
{
    return view == nil ? nil : [_cellTable objectForKey:view];
}
- (void)_setCell:(NSGridCell *)cell forContentView:(NSView *)view
{
    if (view == nil)
        return;
    if (cell == nil)
        [_cellTable removeObjectForKey:view];
    else
        [_cellTable setObject:cell forKey:view];
}
- (void)willRemoveSubview:(NSView *)subview
{
    NSGridCell *cell = [self cellForView:subview];
    if (cell != nil && cell.contentView == subview) {
        [self _setCell:nil forContentView:subview];
        cell->_contentView = nil;
        [self _dimensionDidChange];
    }
    [super willRemoveSubview:subview];
}
- (NSGridRow *)insertRowAtIndex:(long long)i withViews:(NSArray *)views
{
    if (i < 0 || i > self.numberOfRows) return nil;
    NSGridRow *row = [[NSGridRow alloc] init];
    row->_owningGridView = self;
    [_rows insertObject:row atIndex:(NSUInteger)i];
    for (long long c = 0; c < self.numberOfColumns; c++) {
        NSGridCell *cell = [[NSGridCell alloc] init]; cell->_xPlacement = c; cell->_yPlacement = i;
        cell->_row = row; cell->_column = _columns[(NSUInteger)c];
        if (c < (long long)views.count &&
            views[(NSUInteger)c] != PearsGridEmptyCellValue()) {
            NSView *view = views[(NSUInteger)c];
            // Never reparent a view that already belongs to a cell in this
            // grid. Adding it first would trigger willRemoveSubview: and
            // invalidate the original cell's weak-to-strong lookup entry.
            if ([self cellForView:view] == nil) {
                cell->_contentView = view;
                [self addSubview:view];
                [self _setCell:cell forContentView:view];
            }
        }
        [row->_cells addObject:cell];
        NSGridColumn *column = _columns[(NSUInteger)c];
        [column->_cells insertObject:cell atIndex:(NSUInteger)i];
    }
    for (long long r = i + 1; r < self.numberOfRows; r++) {
        NSGridRow *shifted = _rows[(NSUInteger)r];
        for (NSGridCell *cell in shifted->_cells) if ([cell isKindOfClass:[NSGridCell class]]) cell->_yPlacement = r;
    }
    _currentConstraintGeneration++;
    [self _layoutGrid];
    return row;
}
- (NSGridRow *)addRowWithViews:(NSArray *)views { return [self insertRowAtIndex:self.numberOfRows withViews:views ?: @[]]; }
- (NSGridColumn *)insertColumnAtIndex:(long long)i withViews:(NSArray *)views
{
    if (i < 0 || i > self.numberOfColumns) return nil;
    NSGridColumn *column = [[NSGridColumn alloc] init]; [_columns insertObject:column atIndex:(NSUInteger)i];
    column->_owningGridView = self;
    for (long long r = 0; r < self.numberOfRows; r++) {
        NSGridCell *cell = [[NSGridCell alloc] init]; cell->_xPlacement = i; cell->_yPlacement = r;
        cell->_row = _rows[(NSUInteger)r]; cell->_column = column;
        if (r < (long long)views.count &&
            views[(NSUInteger)r] != PearsGridEmptyCellValue()) {
            NSView *view = views[(NSUInteger)r];
            // Keep an existing cell's view in place; duplicate insertion
            // leaves the new cell empty, matching gridViewWithViews:.
            if ([self cellForView:view] == nil) {
                cell->_contentView = view;
                [self addSubview:view];
                [self _setCell:cell forContentView:view];
            }
        }
        NSGridRow *row = _rows[(NSUInteger)r];
        [column->_cells addObject:cell];
        [row->_cells insertObject:cell atIndex:(NSUInteger)i];
        for (long long c = i + 1; c < self.numberOfColumns; c++) {
            NSGridCell *shifted = row->_cells[(NSUInteger)c];
            if ([shifted isKindOfClass:[NSGridCell class]]) shifted->_xPlacement = c;
        }
    }
    _currentConstraintGeneration++;
    [self _layoutGrid];
    return column;
}
- (NSGridColumn *)addColumnWithViews:(NSArray *)views { return [self insertColumnAtIndex:self.numberOfColumns withViews:views ?: @[]]; }
- (void)removeRowAtIndex:(long long)i
{
    if (i < 0 || i >= self.numberOfRows) return;
    NSGridRow *row = _rows[(NSUInteger)i];
    // A merged region cannot retain a hole when one of its tracks is removed.
    // Clear the whole region first, then detach just the removed cells.
    for (id item in row->_cells) {
        if (![item isKindOfClass:[NSGridCell class]]) continue;
        NSGridCell *cell = item;
        NSGridCell *head = cell->_headOfMergedCell;
        if (head != nil) {
            NSRect bounds = [head _findMergeBounds];
            [self _unmergeCellsInRect:bounds];
        }
    }
    for (NSGridCell *cell in row->_cells) if ([cell isKindOfClass:[NSGridCell class]] && cell.contentView) {
        [_cellTable removeObjectForKey:cell.contentView];
        [cell.contentView removeFromSuperview];
    }
    for (id cell in row->_cells)
        if ([cell isKindOfClass:[NSGridCell class]]) [cell _removedFromGridView];
    [_rows removeObjectAtIndex:(NSUInteger)i];
    for (NSGridColumn *col in _columns) if (i < (long long)col->_cells.count) [col->_cells removeObjectAtIndex:(NSUInteger)i];
    for (long long r = i; r < self.numberOfRows; r++) {
        NSGridRow *shifted = _rows[(NSUInteger)r];
        shifted->_yPlacement = r;
        for (long long c = 0; c < self.numberOfColumns; c++) {
            NSGridCell *cell = [shifted cellAtIndex:c];
            if ([cell isKindOfClass:[NSGridCell class]]) cell->_yPlacement = r;
        }
    }
    _currentConstraintGeneration++;
    [self _layoutGrid];
}
- (void)removeColumnAtIndex:(long long)i
{
    if (i < 0 || i >= self.numberOfColumns) return;
    NSGridColumn *column = _columns[(NSUInteger)i];
    for (id item in column->_cells) {
        if (![item isKindOfClass:[NSGridCell class]]) continue;
        NSGridCell *cell = item;
        NSGridCell *head = cell->_headOfMergedCell;
        if (head != nil) {
            NSRect bounds = [head _findMergeBounds];
            [self _unmergeCellsInRect:bounds];
        }
    }
    for (NSGridCell *cell in column->_cells) if ([cell isKindOfClass:[NSGridCell class]] && cell.contentView) {
        [_cellTable removeObjectForKey:cell.contentView];
        [cell.contentView removeFromSuperview];
    }
    for (id cell in column->_cells)
        if ([cell isKindOfClass:[NSGridCell class]]) [cell _removedFromGridView];
    [_columns removeObjectAtIndex:(NSUInteger)i];
    for (long long r = 0; r < self.numberOfRows; r++) {
        NSGridRow *row = _rows[(NSUInteger)r];
        if (i < (long long)row->_cells.count) [row->_cells removeObjectAtIndex:(NSUInteger)i];
        for (long long c = i; c < self.numberOfColumns; c++) {
            NSGridCell *cell = [row cellAtIndex:c];
            if ([cell isKindOfClass:[NSGridCell class]]) cell->_xPlacement = c;
        }
    }
    for (long long c = i; c < self.numberOfColumns; c++)
        ((NSGridColumn *)_columns[(NSUInteger)c])->_xPlacement = c;
    _currentConstraintGeneration++;
    [self _layoutGrid];
}
- (void)moveRowAtIndex:(long long)index toIndex:(long long)newIndex
{
    long long count = self.numberOfRows;
    if (index < 0 || index >= count || newIndex < 0 || newIndex >= count ||
        index == newIndex)
        return;

    NSGridRow *row = _rows[(NSUInteger)index];
    [_rows removeObjectAtIndex:(NSUInteger)index];
    [_rows insertObject:row atIndex:(NSUInteger)newIndex];
    for (long long rowIndex = 0; rowIndex < count; rowIndex++) {
        NSGridRow *current = _rows[(NSUInteger)rowIndex];
        current->_yPlacement = rowIndex;
        for (long long columnIndex = 0; columnIndex < self.numberOfColumns;
             columnIndex++) {
            NSGridCell *cell = [current cellAtIndex:columnIndex];
            if ([cell isKindOfClass:[NSGridCell class]])
                cell->_yPlacement = rowIndex;
            NSGridColumn *column = _columns[(NSUInteger)columnIndex];
            if (rowIndex < (long long)column->_cells.count)
                column->_cells[(NSUInteger)rowIndex] = cell ?: PearsGridEmptyCellValue();
        }
    }
    _currentConstraintGeneration++;
    [self _layoutGrid];
}
- (void)moveColumnAtIndex:(long long)index toIndex:(long long)newIndex
{
    long long count = self.numberOfColumns;
    if (index < 0 || index >= count || newIndex < 0 || newIndex >= count ||
        index == newIndex)
        return;

    NSGridColumn *column = _columns[(NSUInteger)index];
    [_columns removeObjectAtIndex:(NSUInteger)index];
    [_columns insertObject:column atIndex:(NSUInteger)newIndex];
    for (long long rowIndex = 0; rowIndex < self.numberOfRows; rowIndex++) {
        NSGridRow *row = _rows[(NSUInteger)rowIndex];
        NSGridCell *movedCell = [row->_cells objectAtIndex:(NSUInteger)index];
        [row->_cells removeObjectAtIndex:(NSUInteger)index];
        [row->_cells insertObject:movedCell atIndex:(NSUInteger)newIndex];
        for (long long columnIndex = 0; columnIndex < count; columnIndex++) {
            NSGridCell *cell = row->_cells[(NSUInteger)columnIndex];
            if ([cell isKindOfClass:[NSGridCell class]])
                cell->_xPlacement = columnIndex;
        }
    }
    for (long long columnIndex = 0; columnIndex < count; columnIndex++) {
        NSGridColumn *current = _columns[(NSUInteger)columnIndex];
        current->_xPlacement = columnIndex;
        for (long long rowIndex = 0; rowIndex < self.numberOfRows; rowIndex++) {
            current->_cells[(NSUInteger)rowIndex] =
                [_rows[(NSUInteger)rowIndex] cellAtIndex:columnIndex] ?:
                PearsGridEmptyCellValue();
        }
    }
    _currentConstraintGeneration++;
    [self _layoutGrid];
}
- (void)_unmergeCellsInRect:(NSRect)rect
{
    long long firstColumn = (long long)rect.origin.x;
    long long firstRow = (long long)rect.origin.y;
    long long lastColumn = (long long)NSMaxX(rect) - 1;
    long long lastRow = (long long)NSMaxY(rect) - 1;
    if (firstColumn < 0 || firstRow < 0 || lastColumn >= self.numberOfColumns ||
        lastRow >= self.numberOfRows)
        return;

    NSGridCell *cell = [self cellAtColumnIndex:firstColumn rowIndex:firstRow];
    if (![cell isKindOfClass:[NSGridCell class]] || cell->_headOfMergedCell == nil)
        return;
    NSGridCell *head = cell->_headOfMergedCell;
    NSRect oldBounds = [head _findMergeBounds];
    for (long long row = (long long)oldBounds.origin.y;
         row < (long long)NSMaxY(oldBounds); row++) {
        for (long long column = (long long)oldBounds.origin.x;
             column < (long long)NSMaxX(oldBounds); column++) {
            NSGridCell *member = [self cellAtColumnIndex:column rowIndex:row];
            if ([member isKindOfClass:[NSGridCell class]] &&
                PearsGridCellBelongsToMerge(member, head))
                member->_headOfMergedCell = nil;
        }
    }
}
- (void)mergeCellsInHorizontalRange:(NSRange)horizontalRange
                      verticalRange:(NSRange)verticalRange
{
    NSUInteger columns = (NSUInteger)self.numberOfColumns;
    NSUInteger rows = (NSUInteger)self.numberOfRows;
    if (horizontalRange.length == 0 || verticalRange.length == 0 ||
        horizontalRange.location > columns ||
        horizontalRange.length > columns - horizontalRange.location ||
        verticalRange.location > rows ||
        verticalRange.length > rows - verticalRange.location)
        return;

    NSGridCell *head = [self cellAtColumnIndex:(long long)horizontalRange.location
                                       rowIndex:(long long)verticalRange.location];
    if (![head isKindOfClass:[NSGridCell class]])
        return;
    for (NSUInteger row = verticalRange.location;
         row < verticalRange.location + verticalRange.length; row++) {
        for (NSUInteger column = horizontalRange.location;
             column < horizontalRange.location + horizontalRange.length; column++) {
            [self _unmergeCellsInRect:NSMakeRect((double)column, (double)row, 1, 1)];
        }
    }

    head->_headOfMergedCell = head;
    for (NSUInteger row = verticalRange.location;
         row < verticalRange.location + verticalRange.length; row++) {
        for (NSUInteger column = horizontalRange.location;
             column < horizontalRange.location + horizontalRange.length; column++) {
            NSGridCell *member = [self cellAtColumnIndex:(long long)column
                                                  rowIndex:(long long)row];
            if (![member isKindOfClass:[NSGridCell class]] || member == head)
                continue;
            [member.contentView removeFromSuperview];
            member->_contentView = nil;
            member->_headOfMergedCell = head;
        }
    }
    [self _dimensionDidChange];
}
- (void)deleteRow:(NSGridRow *)row { long long i = [_rows indexOfObjectIdenticalTo:row]; if (i != NSNotFound) [self removeRowAtIndex:i]; }
- (void)deleteColumn:(NSGridColumn *)column { long long i = [_columns indexOfObjectIdenticalTo:column]; if (i != NSNotFound) [self removeColumnAtIndex:i]; }
- (long long)indexOfRow:(NSGridRow *)row { NSUInteger i = [_rows indexOfObjectIdenticalTo:row]; return i == NSNotFound ? -1 : (long long)i; }
- (long long)indexOfColumn:(NSGridColumn *)column { NSUInteger i = [_columns indexOfObjectIdenticalTo:column]; return i == NSNotFound ? -1 : (long long)i; }
- (signed char)_expandMergeBounds:(NSRect *)bounds ifNeededForCell:(NSGridCell *)cell
{
    if (bounds == NULL || ![cell isKindOfClass:[NSGridCell class]])
        return 0;
    NSRect mergeBounds = [cell _findMergeBounds];
    if (NSEqualRects(mergeBounds, NSZeroRect) || NSContainsRect(*bounds, mergeBounds))
        return 0;
    *bounds = NSUnionRect(*bounds, mergeBounds);
    return 1;
}
- (signed char)_expandMergeBounds:(NSRect *)bounds ifNeededForRow:(NSGridRow *)row
{
    if (bounds == NULL)
        return 0;
    long long rowIndex = [self indexOfRow:row];
    if (rowIndex < 0 || NSMaxY(*bounds) <= rowIndex || NSMinY(*bounds) >= rowIndex + 1)
        return 0;
    BOOL expanded = NO;
    long long firstColumn = (long long)floor(NSMinX(*bounds));
    long long lastColumn = (long long)ceil(NSMaxX(*bounds));
    if (firstColumn < 0) firstColumn = 0;
    if (lastColumn > self.numberOfColumns) lastColumn = self.numberOfColumns;
    for (long long column = firstColumn; column < lastColumn; column++) {
        NSGridCell *cell = [self cellAtColumnIndex:column rowIndex:rowIndex];
        if ([self _expandMergeBounds:bounds ifNeededForCell:cell])
            expanded = YES;
    }
    return expanded;
}
- (signed char)_expandMergeBounds:(NSRect *)bounds ifNeededForColumnAtIndex:(long long)index
{
    if (bounds == NULL || index < 0 || index >= self.numberOfColumns ||
        NSMaxX(*bounds) <= index || NSMinX(*bounds) >= index + 1)
        return 0;
    BOOL expanded = NO;
    long long firstRow = (long long)floor(NSMinY(*bounds));
    long long lastRow = (long long)ceil(NSMaxY(*bounds));
    if (firstRow < 0) firstRow = 0;
    if (lastRow > self.numberOfRows) lastRow = self.numberOfRows;
    for (long long row = firstRow; row < lastRow; row++) {
        NSGridCell *cell = [self cellAtColumnIndex:index rowIndex:row];
        if ([self _expandMergeBounds:bounds ifNeededForCell:cell])
            expanded = YES;
    }
    return expanded;
}
- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    [self setNeedsUpdateConstraints:YES];
    [self _layoutGrid];
}
- (void)_dimensionDidChange
{
    _currentConstraintGeneration++;
    [self setNeedsUpdateConstraints:YES];
    [self _layoutGrid];
    [self setNeedsDisplay:YES];
}

- (void)updateConstraints
{
    PearsGridDeactivateGeneratedConstraints(self);
    Class constraintClass = NSClassFromString(@"NSLayoutConstraint");
    SEL make = NSSelectorFromString(
        @"constraintWithItem:attribute:relatedBy:toItem:attribute:multiplier:constant:");
    SEL activate = NSSelectorFromString(@"activateConstraints:");
    if (constraintClass == Nil || ![constraintClass respondsToSelector:make] ||
        !PearsGridConstraintEngineAvailable(constraintClass) ||
        ![constraintClass respondsToSelector:activate]) {
        [super updateConstraints];
        return;
    }

    // A track is represented by the shared dimension of its ordinary cells.
    // This avoids adding private guide subviews (which would alter view
    // hierarchy behavior) and naturally makes all cells in a track agree.
    NSMutableArray *constraints = [[NSMutableArray alloc] init];
    for (NSGridRow *row in _rows) {
        for (id item in row->_cells) {
            if (![item isKindOfClass:[NSGridCell class]])
                continue;
            NSGridCell *cell = item;
            NSView *view = cell.contentView;
            if (view == nil || view.superview != self ||
                (cell->_headOfMergedCell != nil &&
                 cell->_headOfMergedCell != cell))
                continue;
            // Custom placement constraints own this content view's placement.
            // Do not activate required frame equations beside them: doing so
            // would make otherwise-valid custom constraints conflict with the
            // grid's fallback allocation. The frame allocator still supplies
            // an initial/fallback frame when Auto Layout is unavailable.
            if (cell.customPlacementConstraints.count != 0) {
                PearsGridSetConstraintsActive(cell.customPlacementConstraints,
                                               YES);
                continue;
            }
            NSRect frame = view.frame;
            const NSInteger positionAttributes[] = {
                PearsGridLayoutAttributeLeading,
                PearsGridLayoutAttributeBottom
            };
            const double positionConstants[] = {
                frame.origin.x - self.bounds.origin.x,
                frame.origin.y - self.bounds.origin.y
            };
            for (NSUInteger index = 0; index < 2; index++) {
                id constraint = ((id (*)(id, SEL, id, NSInteger, NSInteger,
                                         id, NSInteger, double, double))objc_msgSend)(
                    constraintClass, make, view, positionAttributes[index], 0,
                    self, positionAttributes[index], 1.0,
                    positionConstants[index]);
                if (constraint != nil)
                    [constraints addObject:constraint];
            }
        }
    }
    // Each unmerged cell participates in one row and one column track. Use
    // equality constraints between peer content views as the shared variables;
    // merged cells and cells with client-owned placement constraints are left
    // to the frame allocator so they cannot introduce conflicting equations.
    const NSInteger trackAttributes[] = {
        PearsGridLayoutAttributeWidth, PearsGridLayoutAttributeHeight
    };
    NSArray *tracks[] = { _columns, _rows };
    for (NSUInteger axis = 0; axis < 2; axis++) {
        for (id track in tracks[axis]) {
            if ((axis == 0 && ((NSGridColumn *)track).isHidden) ||
                (axis == 1 && ((NSGridRow *)track).isHidden))
                continue;
            NSView *firstView = nil;
            NSArray *cells = axis == 0 ? ((NSGridColumn *)track)->_cells :
                                        ((NSGridRow *)track)->_cells;
            for (id candidate in cells) {
                if (![candidate isKindOfClass:[NSGridCell class]])
                    continue;
                NSGridCell *cell = candidate;
                NSView *view = cell.contentView;
                if (view == nil || view.superview != self ||
                    cell.customPlacementConstraints.count != 0 ||
                    (cell->_headOfMergedCell != nil &&
                     cell->_headOfMergedCell != cell))
                    continue;
                if (firstView == nil) {
                    firstView = view;
                    NSRect frame = view.frame;
                    double extent = axis == 0 ? frame.size.width :
                                                  frame.size.height;
                    id size = ((id (*)(id, SEL, id, NSInteger, NSInteger,
                                       id, NSInteger, double, double))objc_msgSend)(
                        constraintClass, make, firstView, trackAttributes[axis],
                        0, nil, 0, 1.0, extent);
                    if (size != nil)
                        [constraints addObject:size];
                    continue;
                }
                id equality = ((id (*)(id, SEL, id, NSInteger, NSInteger,
                                       id, NSInteger, double, double))objc_msgSend)(
                    constraintClass, make, view, trackAttributes[axis], 0,
                    firstView, trackAttributes[axis], 1.0, 0.0);
                if (equality != nil)
                    [constraints addObject:equality];
            }
        }
    }
    if (constraints.count != 0)
        ((void (*)(id, SEL, id))objc_msgSend)(constraintClass, activate,
                                               constraints);
    objc_setAssociatedObject(self, &PearsGridGeneratedConstraintsKey,
                             constraints, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [super updateConstraints];
}
- (double)_automaticWidthForColumn:(NSGridColumn *)column
{
    double result = 0;
    for (NSGridCell *cell in column->_cells) {
        if (![cell isKindOfClass:[NSGridCell class]] || !cell.contentView) continue;
        double width = cell.contentView.frame.size.width;
        if ([cell.contentView respondsToSelector:@selector(intrinsicContentSize)]) {
            NSSize intrinsic = cell.contentView.intrinsicContentSize;
            if (isfinite(intrinsic.width) && intrinsic.width > width)
                width = intrinsic.width;
        }
        if (isfinite(width) && width > result) result = width;
    }
    return result;
}
- (double)_automaticHeightForRow:(NSGridRow *)row
{
    double result = 0;
    for (NSGridCell *cell in row->_cells) {
        if (![cell isKindOfClass:[NSGridCell class]] || !cell.contentView) continue;
        double height = cell.contentView.frame.size.height;
        if ([cell.contentView respondsToSelector:@selector(intrinsicContentSize)]) {
            NSSize intrinsic = cell.contentView.intrinsicContentSize;
            if (isfinite(intrinsic.height) && intrinsic.height > height)
                height = intrinsic.height;
        }
        if (isfinite(height) && height > result) result = height;
    }
    return result;
}
- (void)_layoutGrid
{
    [self setNeedsUpdateConstraints:YES];
    NSUInteger columnCount = _columns.count, rowCount = _rows.count;
    if (columnCount == 0 || rowCount == 0)
        return;
    double *widths = calloc(columnCount, sizeof(double));
    double *heights = calloc(rowCount, sizeof(double));
    double *columnContentX = calloc(columnCount, sizeof(double));
    double *columnContentWidth = calloc(columnCount, sizeof(double));
    double *rowContentY = calloc(rowCount, sizeof(double));
    double *rowContentHeight = calloc(rowCount, sizeof(double));
    if (!widths || !heights || !columnContentX || !columnContentWidth ||
        !rowContentY || !rowContentHeight) {
        free(widths); free(heights); free(columnContentX);
        free(columnContentWidth); free(rowContentY); free(rowContentHeight);
        return;
    }
    double totalWidth = 0, totalHeight = 0;
    NSUInteger visibleColumns = 0, visibleRows = 0;
    for (NSUInteger c = 0; c < columnCount; c++) {
        NSGridColumn *column = _columns[c];
        widths[c] = column.isHidden ? 0 : (column.width > 0 ? column.width : [self _automaticWidthForColumn:column]);
        if (!column.isHidden) {
            widths[c] += column.leadingPadding + column.trailingPadding;
            totalWidth += widths[c]; visibleColumns++;
        }
    }
    for (NSUInteger r = 0; r < rowCount; r++) {
        NSGridRow *row = _rows[r];
        heights[r] = row.isHidden ? 0 : (row.height > 0 ? row.height : [self _automaticHeightForRow:row]);
        if (!row.isHidden) {
            heights[r] += row.topPadding + row.bottomPadding;
            totalHeight += heights[r]; visibleRows++;
        }
    }
    // A merged view contributes an intrinsic minimum to its whole span, not
    // independently to each member track. Grow visible tracks evenly when the
    // current automatic/explicit sizes cannot contain that minimum.
    for (NSUInteger r = 0; r < rowCount; r++) {
        NSGridRow *row = _rows[r];
        for (NSUInteger c = 0; c < columnCount; c++) {
            NSGridCell *cell = [row cellAtIndex:(long long)c];
            if (![cell isKindOfClass:[NSGridCell class]] ||
                cell.contentView == nil ||
                (cell->_headOfMergedCell != nil && cell->_headOfMergedCell != cell))
                continue;
            NSRect span = [cell _findMergeBounds];
            NSUInteger first = (NSUInteger)span.origin.x;
            NSUInteger end = MIN(columnCount, first + (NSUInteger)span.size.width);
            NSUInteger tracks = 0;
            double current = 0.0;
            for (NSUInteger track = first; track < end; track++) {
                if (!((NSGridColumn *)_columns[track]).isHidden) {
                    current += widths[track];
                    tracks++;
                }
            }
            if (tracks == 0)
                continue;
            double intrinsicWidth = cell.contentView.frame.size.width;
            if ([cell.contentView respondsToSelector:@selector(intrinsicContentSize)]) {
                NSSize intrinsic = cell.contentView.intrinsicContentSize;
                if (isfinite(intrinsic.width) && intrinsic.width > intrinsicWidth)
                    intrinsicWidth = intrinsic.width;
            }
            if (!isfinite(intrinsicWidth))
                continue;
            double required = fmax(0.0, intrinsicWidth);
            double extra = fmax(0.0, required - current -
                (tracks > 1 ? (tracks - 1) * _colSpacing : 0.0));
            if (extra > 0.0) {
                double each = extra / (double)tracks;
                for (NSUInteger track = first; track < end; track++)
                    if (!((NSGridColumn *)_columns[track]).isHidden)
                        widths[track] += each;
                totalWidth += extra;
            }
        }
    }
    for (NSUInteger c = 0; c < columnCount; c++) {
        for (NSUInteger r = 0; r < rowCount; r++) {
            NSGridCell *cell = [self cellAtColumnIndex:(long long)c
                                                rowIndex:(long long)r];
            if (![cell isKindOfClass:[NSGridCell class]] ||
                cell.contentView == nil ||
                (cell->_headOfMergedCell != nil && cell->_headOfMergedCell != cell))
                continue;
            NSRect span = [cell _findMergeBounds];
            NSUInteger first = (NSUInteger)span.origin.y;
            NSUInteger end = MIN(rowCount, first + (NSUInteger)span.size.height);
            NSUInteger tracks = 0;
            double current = 0.0;
            for (NSUInteger track = first; track < end; track++) {
                if (!((NSGridRow *)_rows[track]).isHidden) {
                    current += heights[track];
                    tracks++;
                }
            }
            if (tracks == 0)
                continue;
            double intrinsicHeight = cell.contentView.frame.size.height;
            if ([cell.contentView respondsToSelector:@selector(intrinsicContentSize)]) {
                NSSize intrinsic = cell.contentView.intrinsicContentSize;
                if (isfinite(intrinsic.height) && intrinsic.height > intrinsicHeight)
                    intrinsicHeight = intrinsic.height;
            }
            if (!isfinite(intrinsicHeight))
                continue;
            double required = fmax(0.0, intrinsicHeight);
            double extra = fmax(0.0, required - current -
                (tracks > 1 ? (tracks - 1) * _rowSpacing : 0.0));
            if (extra > 0.0) {
                double each = extra / (double)tracks;
                for (NSUInteger track = first; track < end; track++)
                    if (!((NSGridRow *)_rows[track]).isHidden)
                        heights[track] += each;
                totalHeight += extra;
            }
        }
    }
    if (visibleColumns > 1) totalWidth += (visibleColumns - 1) * _colSpacing;
    if (visibleRows > 1) totalHeight += (visibleRows - 1) * _rowSpacing;
    double x = NSMinX(self.bounds) + (self.bounds.size.width - totalWidth) * 0.5;
    double top = NSMinY(self.bounds) + (self.bounds.size.height + totalHeight) * 0.5;
    for (NSUInteger c = 0; c < columnCount; c++) {
        NSGridColumn *column = _columns[c];
        if (column.isHidden) {
            columnContentX[c] = x;
            continue;
        }
        columnContentX[c] = x + column.leadingPadding;
        columnContentWidth[c] = fmax(0.0, widths[c] -
            column.leadingPadding - column.trailingPadding);
        x += widths[c] + _colSpacing;
    }
    double rowTop = top;
    for (NSUInteger r = 0; r < rowCount; r++) {
        NSGridRow *row = _rows[r];
        if (row.isHidden) {
            rowContentY[r] = rowTop;
            continue;
        }
        rowContentHeight[r] = fmax(0.0, heights[r] -
            row.topPadding - row.bottomPadding);
        rowContentY[r] = rowTop - row.topPadding - rowContentHeight[r];
        rowTop -= heights[r] + _rowSpacing;
    }

    for (NSUInteger r = 0; r < rowCount; r++) {
        NSGridRow *row = _rows[r];
        for (NSUInteger c = 0; c < columnCount; c++) {
             NSGridCell *cell = [row cellAtIndex:(long long)c];
             if (![cell isKindOfClass:[NSGridCell class]] ||
                 cell.contentView == nil)
                 continue;

             // Hidden tracks collapse to zero size. Explicitly clear the
             // content frame as well: skipping layout alone leaves the view
             // at its last visible position and size.
             if (row.isHidden || ((NSGridColumn *)_columns[c]).isHidden) {
                 [cell.contentView setFrame:NSZeroRect];
                 continue;
             }

            NSGridCell *head = cell->_headOfMergedCell;
            if (head != nil && head != cell)
                continue;
            NSRect span = [cell _findMergeBounds];
            long long firstColumn = (long long)span.origin.x;
            long long firstRow = (long long)span.origin.y;
            long long lastColumn = (long long)NSMaxX(span) - 1;
            long long lastRow = (long long)NSMaxY(span) - 1;
            if (firstColumn < 0 || firstRow < 0 ||
                lastColumn >= (long long)columnCount ||
                lastRow >= (long long)rowCount)
                continue;

            double right = columnContentX[(NSUInteger)lastColumn] +
                columnContentWidth[(NSUInteger)lastColumn];
            double bottom = rowContentY[(NSUInteger)lastRow];
            double upper = rowContentY[(NSUInteger)firstRow] +
                rowContentHeight[(NSUInteger)firstRow];
            double left = columnContentX[(NSUInteger)firstColumn];
            for (long long column = firstColumn; column < lastColumn; column++)
                right += _colSpacing;
            for (long long rowIndex = firstRow; rowIndex < lastRow; rowIndex++)
                bottom -= _rowSpacing;
            if (isfinite(left) && isfinite(right) &&
                isfinite(bottom) && isfinite(upper))
                [cell.contentView setFrame:NSMakeRect(left, bottom,
                    fmax(0.0, right - left), fmax(0.0, upper - bottom))];
        }
    }
    free(columnContentX);
    free(columnContentWidth);
    free(rowContentY);
    free(rowContentHeight);
    free(widths);
    free(heights);
    [self setNeedsDisplay:YES];
}
@end
