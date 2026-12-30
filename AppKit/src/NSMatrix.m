// SPDX-License-Identifier: MIT
#import <AppKit/NSMatrix.h>
#import <AppKit/NSCell.h>
#import <Foundation/NSArray.h>
#import <objc/runtime.h>
#import <Foundation/NSNumber.h>

@implementation NSMatrix

static const void *NSMatrixAllowsEmptySelectionKey = &NSMatrixAllowsEmptySelectionKey;
static const void *NSMatrixSelectedCellsKey = &NSMatrixSelectedCellsKey;

- (instancetype)initWithFrame:(NSRect)frame mode:(NSUInteger)mode cellClass:(Class)cellClass numberOfRows:(NSInteger)rows numberOfColumns:(NSInteger)columns {
    if (mode > NSListModeMatrix || rows < 0 || columns < 0) return nil;
    self = [super initWithFrame:frame];
    if (!self) return nil;
    _numRows = rows;
    _numCols = columns;
    _selectedRow = -1;
    _selectedCol = -1;
    _cellClass = cellClass ?: [NSCell class];
    self.mode = (NSMatrixMode)mode;
    NSMutableArray *cells = [NSMutableArray arrayWithCapacity:(NSUInteger)rows * (NSUInteger)columns];
    for (NSInteger i = 0; i < rows * columns; i++) {
        id cell = [[_cellClass alloc] init];
        if (!cell) return nil;
        [cells addObject:cell];
    }
    _cells = cells;
    return self;
}

- (NSMatrixMode)mode {
    if (_mFlags.listMode) return NSListModeMatrix;
    if (_mFlags.highlightMode) return NSHighlightModeMatrix;
    return NSRadioModeMatrix;
}

- (void)setMode:(NSMatrixMode)mode {
    if (mode > NSListModeMatrix) return;
    _mFlags.radioMode = mode == NSRadioModeMatrix;
    _mFlags.highlightMode = mode == NSHighlightModeMatrix;
    _mFlags.listMode = mode == NSListModeMatrix;
}

- (NSInteger)numberOfRows { return _numRows; }
- (NSInteger)numberOfColumns { return _numCols; }

- (NSCell *)cellAtRow:(NSInteger)row column:(NSInteger)column {
    if (row < 0 || column < 0 || row >= _numRows || column >= _numCols) return nil;
    return _cells[(NSUInteger)row * (NSUInteger)_numCols + (NSUInteger)column];
}

- (NSCell *)selectedCell { return _selectedCell; }
- (NSInteger)selectedRow { return _selectedRow; }
- (NSInteger)selectedColumn { return _selectedCol; }

- (BOOL)allowsEmptySelection {
    return [objc_getAssociatedObject(self, NSMatrixAllowsEmptySelectionKey) boolValue];
}

- (void)setAllowsEmptySelection:(BOOL)allowsEmptySelection {
    objc_setAssociatedObject(self, NSMatrixAllowsEmptySelectionKey, @(allowsEmptySelection), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSArray *)selectedCells {
    NSArray *cells = objc_getAssociatedObject(self, NSMatrixSelectedCellsKey);
    return cells ?: (_selectedCell ? @[_selectedCell] : @[]);
}

- (void)selectCellAtRow:(NSInteger)row column:(NSInteger)column {
    NSCell *cell = [self cellAtRow:row column:column];
    if (!cell) return;
    for (NSCell *previous in [self selectedCells]) {
        if (previous != cell) [previous setHighlighted:NO];
    }
    _selectedCell = cell;
    _selectedRow = row;
    _selectedCol = column;
    [cell setHighlighted:YES];
    objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, @[cell], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)setSelectionFrom:(NSInteger)from to:(NSInteger)to anchor:(NSInteger)anchor highlight:(BOOL)highlight {
    NSInteger cellCount = _numRows * _numCols;
    if (from < 0 || to < 0 || anchor < 0 || from >= cellCount || to >= cellCount ||
        anchor >= cellCount || _numCols <= 0) {
        return;
    }

    NSInteger first = from < to ? from : to;
    NSInteger last = from < to ? to : from;
    NSMutableArray *selection = [NSMutableArray arrayWithCapacity:(NSUInteger)(last - first + 1)];
    for (NSInteger index = first; index <= last; index++) {
        NSCell *cell = _cells[(NSUInteger)index];
        if (cell) [selection addObject:cell];
    }
    if (selection.count == 0) return;

    NSArray *previousSelection = [self selectedCells];
    for (NSCell *cell in previousSelection) {
        if (![selection containsObject:cell]) [cell setHighlighted:NO];
    }
    for (NSCell *cell in selection) [cell setHighlighted:highlight];
    _selectedCell = _cells[(NSUInteger)anchor];
    _selectedRow = anchor / _numCols;
    _selectedCol = anchor % _numCols;
    objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, [selection copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)deselectSelectedCell {
    if (![self allowsEmptySelection]) return;
    [self deselectAllCells];
}

- (void)deselectAllCells {
    for (NSCell *cell in [self selectedCells]) [cell setHighlighted:NO];
    _selectedCell = nil;
    _selectedRow = -1;
    _selectedCol = -1;
    objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (BOOL)isSelectionByRect { return _mFlags.selectionByRect != 0; }
- (void)setSelectionByRect:(BOOL)value { _mFlags.selectionByRect = value ? 1U : 0U; }

- (Class)cellClass { return _cellClass; }

- (void)setCellClass:(Class)cellClass {
    if (!cellClass || ![cellClass isSubclassOfClass:[NSCell class]] || cellClass == _cellClass) return;
    NSMutableArray *replacement = [NSMutableArray arrayWithCapacity:(NSUInteger)_numRows * (NSUInteger)_numCols];
    for (NSInteger index = 0; index < _numRows * _numCols; index++) {
        id cell = [[cellClass alloc] init];
        if (!cell) return;
        [replacement addObject:cell];
    }
    for (NSCell *cell in [self selectedCells]) [cell setHighlighted:NO];
    _cellClass = cellClass;
    _cells = replacement;
    _selectedCell = nil;
    _selectedRow = -1;
    _selectedCol = -1;
    objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSCell *)prototype { return _protoCell; }

- (void)setPrototype:(NSCell *)prototype {
    if (prototype && ![prototype isKindOfClass:[NSCell class]]) return;
    _protoCell = [prototype copy];
}

- (void)renewRows:(NSInteger)rows columns:(NSInteger)columns {
    if (rows < 0 || columns < 0) return;
    NSMutableArray *cells = [NSMutableArray arrayWithCapacity:(NSUInteger)rows * (NSUInteger)columns];
    for (NSInteger row = 0; row < rows; row++) {
        for (NSInteger column = 0; column < columns; column++) {
            id cell = (row < _numRows && column < _numCols)
             ? [self cellAtRow:row column:column] : (_protoCell ? [_protoCell copy] : [[_cellClass alloc] init]);
            if (!cell) return;
            [cells addObject:cell];
        }
    }
    _cells = cells;
    _numRows = rows;
    _numCols = columns;
    if (_selectedRow >= rows || _selectedCol >= columns) {
        _selectedCell = nil;
        _selectedRow = -1;
        _selectedCol = -1;
        objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
}
@end
