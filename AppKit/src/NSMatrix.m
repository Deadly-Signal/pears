// SPDX-License-Identifier: MIT
#import <AppKit/NSMatrix.h>
#import <AppKit/NSCell.h>
#import <Foundation/NSArray.h>

@implementation NSMatrix

- (instancetype)initWithFrame:(NSRect)frame mode:(NSUInteger)mode cellClass:(Class)cellClass numberOfRows:(NSInteger)rows numberOfColumns:(NSInteger)columns {
    (void)mode;
    if (rows < 0 || columns < 0) return nil;
    self = [super initWithFrame:frame];
    if (!self) return nil;
    _numRows = rows;
    _numCols = columns;
    _selectedRow = -1;
    _selectedCol = -1;
    _cellClass = cellClass ?: [NSCell class];
    NSMutableArray *cells = [NSMutableArray arrayWithCapacity:(NSUInteger)rows * (NSUInteger)columns];
    for (NSInteger i = 0; i < rows * columns; i++) {
        id cell = [[_cellClass alloc] init];
        if (!cell) return nil;
        [cells addObject:cell];
    }
    _cells = cells;
    return self;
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
    _cellClass = cellClass;
    _cells = replacement;
    _selectedCell = nil;
    _selectedRow = -1;
    _selectedCol = -1;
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
    }
}
@end
