// SPDX-License-Identifier: MIT
#import <AppKit/NSGridView.h>
#import <Foundation/NSMutableArray.h>
#import <dispatch/dispatch.h>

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

@interface NSGridCell () {
@public
    NSView *_contentView;
    long long _xPlacement, _yPlacement;
}
@end
@interface NSGridRow () {
@public
    NSMutableArray *_cells;
    long long _yPlacement, _rowAlignment;
    double _height, _topPadding, _bottomPadding;
}
@end
@interface NSGridColumn () {
@public
    NSMutableArray *_cells;
    long long _xPlacement;
    double _width, _leadingPadding, _trailingPadding;
}
@end

@implementation NSGridCell
- (NSView *)contentView { return _contentView; }
- (long long)xPlacement { return _xPlacement; }
- (void)setXPlacement:(long long)value { _xPlacement = value; }
- (long long)yPlacement { return _yPlacement; }
- (void)setYPlacement:(long long)value { _yPlacement = value; }
@end

@implementation NSGridRow
- (instancetype)init { if ((self = [super init])) _cells = [[NSMutableArray alloc] init]; return self; }
- (long long)numberOfCells { return (long long)[_cells count]; }
- (long long)yPlacement { return _yPlacement; }
- (void)setYPlacement:(long long)v { _yPlacement = v; }
- (long long)rowAlignment { return _rowAlignment; }
- (void)setRowAlignment:(long long)v { _rowAlignment = v; }
- (double)height { return _height; }
- (void)setHeight:(double)v { _height = v; }
- (double)topPadding { return _topPadding; }
- (void)setTopPadding:(double)v { _topPadding = v; }
- (double)bottomPadding { return _bottomPadding; }
- (void)setBottomPadding:(double)v { _bottomPadding = v; }
- (NSGridCell *)cellAtIndex:(long long)i { return i >= 0 && i < (long long)_cells.count ? _cells[(NSUInteger)i] : nil; }
@end

@implementation NSGridColumn
- (instancetype)init { if ((self = [super init])) _cells = [[NSMutableArray alloc] init]; return self; }
- (long long)numberOfCells { return (long long)[_cells count]; }
- (long long)xPlacement { return _xPlacement; }
- (void)setXPlacement:(long long)v { _xPlacement = v; }
- (double)width { return _width; }
- (void)setWidth:(double)v { _width = v; }
- (double)leadingPadding { return _leadingPadding; }
- (void)setLeadingPadding:(double)v { _leadingPadding = v; }
- (double)trailingPadding { return _trailingPadding; }
- (void)setTrailingPadding:(double)v { _trailingPadding = v; }
- (NSGridCell *)cellAtIndex:(long long)i { return i >= 0 && i < (long long)_cells.count ? _cells[(NSUInteger)i] : nil; }
@end

@implementation NSGridView
- (instancetype)initWithFrame:(NSRect)frame
{
    if ((self = [super initWithFrame:frame])) {
        _columns = [[NSMutableArray alloc] init];
        _rows = [[NSMutableArray alloc] init];
        _cellTable = [[NSMutableArray alloc] init];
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
    NSGridCell *cell = [[NSGridCell alloc] init];
    cell->_contentView = view; cell->_xPlacement = c; cell->_yPlacement = r;
    NSGridRow *row = _rows[(NSUInteger)r]; NSGridColumn *col = _columns[(NSUInteger)c];
    while (row->_cells.count < (NSUInteger)self.numberOfColumns)
        [row->_cells addObject:PearsGridEmptyCellValue()];
    while (col->_cells.count < (NSUInteger)self.numberOfRows)
        [col->_cells addObject:PearsGridEmptyCellValue()];
    row->_cells[(NSUInteger)c] = cell; col->_cells[(NSUInteger)r] = cell;
    [self addSubview:view];
}
- (long long)numberOfRows { return (long long)_rows.count; }
- (long long)numberOfColumns { return (long long)_columns.count; }
- (long long)xPlacement { return _xPlacement; }
- (void)setXPlacement:(long long)v { _xPlacement = v; }
- (long long)yPlacement { return _yPlacement; }
- (void)setYPlacement:(long long)v { _yPlacement = v; }
- (long long)rowAlignment { return _rowAlignment; }
- (void)setRowAlignment:(long long)v { _rowAlignment = v; }
- (double)rowSpacing { return _rowSpacing; }
- (void)setRowSpacing:(double)v { if (v >= 0) _rowSpacing = v; }
- (double)columnSpacing { return _colSpacing; }
- (void)setColumnSpacing:(double)v { if (v >= 0) _colSpacing = v; }
- (NSGridRow *)rowAtIndex:(long long)i { return i >= 0 && i < self.numberOfRows ? _rows[(NSUInteger)i] : nil; }
- (NSGridColumn *)columnAtIndex:(long long)i { return i >= 0 && i < self.numberOfColumns ? _columns[(NSUInteger)i] : nil; }
- (NSGridCell *)cellAtColumnIndex:(long long)c rowIndex:(long long)r
{
    return [[self rowAtIndex:r] cellAtIndex:c];
}
- (NSGridCell *)cellForView:(NSView *)view
{
    for (NSGridRow *row in _rows) for (NSGridCell *cell in row->_cells)
        if ([cell isKindOfClass:[NSGridCell class]] && cell.contentView == view) return cell;
    return nil;
}
- (NSGridRow *)insertRowAtIndex:(long long)i withViews:(NSArray *)views
{
    if (i < 0 || i > self.numberOfRows) return nil;
    NSGridRow *row = [[NSGridRow alloc] init];
    [_rows insertObject:row atIndex:(NSUInteger)i];
    for (long long c = 0; c < self.numberOfColumns; c++) {
        NSGridCell *cell = [[NSGridCell alloc] init]; cell->_xPlacement = c; cell->_yPlacement = i;
        if (c < (long long)views.count &&
            views[(NSUInteger)c] != PearsGridEmptyCellValue()) {
            cell->_contentView = views[(NSUInteger)c]; [self addSubview:cell->_contentView];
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
    return row;
}
- (NSGridRow *)addRowWithViews:(NSArray *)views { return [self insertRowAtIndex:self.numberOfRows withViews:views ?: @[]]; }
- (NSGridColumn *)insertColumnAtIndex:(long long)i withViews:(NSArray *)views
{
    if (i < 0 || i > self.numberOfColumns) return nil;
    NSGridColumn *column = [[NSGridColumn alloc] init]; [_columns insertObject:column atIndex:(NSUInteger)i];
    for (long long r = 0; r < self.numberOfRows; r++) {
        NSGridCell *cell = [[NSGridCell alloc] init]; cell->_xPlacement = i; cell->_yPlacement = r;
        if (r < (long long)views.count &&
            views[(NSUInteger)r] != PearsGridEmptyCellValue()) {
            cell->_contentView = views[(NSUInteger)r]; [self addSubview:cell->_contentView];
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
    return column;
}
- (NSGridColumn *)addColumnWithViews:(NSArray *)views { return [self insertColumnAtIndex:self.numberOfColumns withViews:views ?: @[]]; }
- (void)removeRowAtIndex:(long long)i
{
    if (i < 0 || i >= self.numberOfRows) return;
    NSGridRow *row = _rows[(NSUInteger)i];
    for (NSGridCell *cell in row->_cells) if ([cell isKindOfClass:[NSGridCell class]] && cell.contentView) [cell.contentView removeFromSuperview];
    [_rows removeObjectAtIndex:(NSUInteger)i];
    for (NSGridColumn *col in _columns) if (i < (long long)col->_cells.count) [col->_cells removeObjectAtIndex:(NSUInteger)i];
    _currentConstraintGeneration++;
}
- (void)removeColumnAtIndex:(long long)i
{
    if (i < 0 || i >= self.numberOfColumns) return;
    NSGridColumn *column = _columns[(NSUInteger)i];
    for (NSGridCell *cell in column->_cells) if ([cell isKindOfClass:[NSGridCell class]] && cell.contentView) [cell.contentView removeFromSuperview];
    [_columns removeObjectAtIndex:(NSUInteger)i];
    for (NSGridRow *row in _rows) if (i < (long long)row->_cells.count) [row->_cells removeObjectAtIndex:(NSUInteger)i];
    _currentConstraintGeneration++;
}
- (void)deleteRow:(NSGridRow *)row { long long i = [_rows indexOfObjectIdenticalTo:row]; if (i != NSNotFound) [self removeRowAtIndex:i]; }
- (void)deleteColumn:(NSGridColumn *)column { long long i = [_columns indexOfObjectIdenticalTo:column]; if (i != NSNotFound) [self removeColumnAtIndex:i]; }
- (long long)indexOfRow:(NSGridRow *)row { NSUInteger i = [_rows indexOfObjectIdenticalTo:row]; return i == NSNotFound ? -1 : (long long)i; }
- (long long)indexOfColumn:(NSGridColumn *)column { NSUInteger i = [_columns indexOfObjectIdenticalTo:column]; return i == NSNotFound ? -1 : (long long)i; }
// TODO: implement Tahoe constraint generation, merged-cell semantics, and auto layout/rendering.
@end
