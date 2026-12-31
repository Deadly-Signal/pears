// SPDX-License-Identifier: MIT
#import <AppKit/NSMatrix.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSApplication.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>

@interface NSMatrix (PearsMatrixInternal)
- (void)pears_setSelection:(NSArray *)selection anchor:(NSCell *)anchor;
- (void)pears_refreshSelection:(NSArray *)candidates anchor:(NSCell *)anchor;
- (void)pears_moveByRowDelta:(NSInteger)rowDelta columnDelta:(NSInteger)columnDelta
                      extend:(BOOL)extend;
- (void)addRowWithCells:(NSArray *)cells;
- (void)insertRow:(NSInteger)row withCells:(NSArray *)cells;
- (void)addColumnWithCells:(NSArray *)cells;
- (void)insertColumn:(NSInteger)column withCells:(NSArray *)cells;
@end

@implementation NSMatrix

static const void *NSMatrixAllowsEmptySelectionKey = &NSMatrixAllowsEmptySelectionKey;
static const void *NSMatrixSelectedCellsKey = &NSMatrixSelectedCellsKey;
static const void *NSMatrixAnchorKey = &NSMatrixAnchorKey;

static BOOL PearsNSMatrixEventExtendsSelection(id sender)
{
    if (![sender isKindOfClass:[NSEvent class]]) return NO;
    NSEventModifierFlags flags = ((NSEvent *)sender).modifierFlags;
    return (flags & NSEventModifierFlagShift) != 0;
}

- (BOOL)isFlipped { return YES; }

- (void)calcSize
{
    if (_mFlags.autosizeCells && _numRows > 0 && _numCols > 0) {
        NSRect bounds = self.bounds;
        _cellSize.width = (bounds.size.width - (_numCols - 1) * _intercell.width) / _numCols;
        _cellSize.height = (bounds.size.height - (_numRows - 1) * _intercell.height) / _numRows;
        if (_cellSize.width < 0.0) _cellSize.width = 0.0;
        if (_cellSize.height < 0.0) _cellSize.height = 0.0;
    }
    _mFlags.cellSizeNeedsAutorecalc = 0;
}

- (NSSize)cellSize
{
    if (_mFlags.cellSizeNeedsAutorecalc) [self calcSize];
    return _cellSize;
}

- (void)setCellSize:(NSSize)size
{
    if (!isfinite(size.width) || !isfinite(size.height) ||
        size.width < 0.0 || size.height < 0.0) return;
    _cellSize = size;
    _mFlags.cellSizeNeedsAutorecalc = 0;
    [self setNeedsDisplay:YES];
}

- (NSSize)intercellSpacing { return _intercell; }

- (void)setIntercellSpacing:(NSSize)spacing
{
    if (!isfinite(spacing.width) || !isfinite(spacing.height) ||
        spacing.width < 0.0 || spacing.height < 0.0) return;
    _intercell = spacing;
    _mFlags.cellSizeNeedsAutorecalc = 1;
    [self setNeedsDisplay:YES];
}

- (void)setFrameSize:(NSSize)size
{
    [super setFrameSize:size];
    if (_mFlags.autosizeCells || _mFlags.autorecalculatesCellSize)
        _mFlags.cellSizeNeedsAutorecalc = 1;
    [self setNeedsDisplay:YES];
}

- (NSRect)cellFrameAtRow:(NSInteger)row column:(NSInteger)column
{
    if (row < 0 || column < 0 || row >= _numRows || column >= _numCols) return NSZeroRect;
    NSSize size = self.cellSize;
    CGFloat x = column * (size.width + _intercell.width);
    CGFloat rowOffset = row * (size.height + _intercell.height);
    CGFloat y = self.isFlipped ? rowOffset :
        self.bounds.size.height - size.height - rowOffset;
    return NSMakeRect(x, y, size.width, size.height);
}

- (BOOL)getRow:(NSInteger *)row column:(NSInteger *)column forPoint:(NSPoint)point
{
    if (row) *row = -1;
    if (column) *column = -1;
    if (_numRows <= 0 || _numCols <= 0 || !isfinite(point.x) || !isfinite(point.y) ||
        point.x < 0.0 || point.y < 0.0 ||
        point.x >= self.bounds.size.width || point.y >= self.bounds.size.height) return NO;
    NSSize size = self.cellSize;
    CGFloat dx = size.width + _intercell.width;
    CGFloat dy = size.height + _intercell.height;
    if (dx <= 0.0 || dy <= 0.0) return NO;
    NSInteger col = (NSInteger)(point.x / dx);
    CGFloat fromTop = self.isFlipped ? point.y : self.bounds.size.height - point.y;
    if (!self.isFlipped && fromTop >= self.bounds.size.height)
        fromTop = nextafter(self.bounds.size.height, 0.0);
    NSInteger r = (NSInteger)(fromTop / dy);
    if (col < 0 || col >= _numCols || r < 0 || r >= _numRows) return NO;
    NSRect frame = [self cellFrameAtRow:r column:col];
    if (!NSPointInRect(point, frame)) return NO;
    if (row) *row = r;
    if (column) *column = col;
    return YES;
}

- (instancetype)initWithFrame:(NSRect)frame mode:(NSUInteger)mode cellClass:(Class)cellClass
                 numberOfRows:(NSInteger)rows numberOfColumns:(NSInteger)columns
{
    if (mode > NSListModeMatrix || rows < 0 || columns < 0 ||
        (columns != 0 && rows > NSIntegerMax / columns)) return nil;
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
        if ([cell respondsToSelector:@selector(setControlView:)])
            [cell setControlView:self];
        [cells addObject:cell];
    }
    _cells = cells;
    return self;
}

- (NSMatrixMode)mode
{
    if (_mFlags.listMode) return NSListModeMatrix;
    if (_mFlags.highlightMode) return NSHighlightModeMatrix;
    return NSRadioModeMatrix;
}

- (void)setMode:(NSMatrixMode)mode
{
    if (mode > NSListModeMatrix) return;
    _mFlags.radioMode = mode == NSRadioModeMatrix;
    _mFlags.highlightMode = mode == NSHighlightModeMatrix;
    _mFlags.listMode = mode == NSListModeMatrix;
    NSArray *selected = [self selectedCells];
    if (mode != NSListModeMatrix && selected.count > 1) {
        NSCell *keep = _selectedCell ?: selected.lastObject;
        [self pears_setSelection:keep ? @[keep] : @[] anchor:keep];
    }
}

- (NSInteger)numberOfRows { return _numRows; }
- (NSInteger)numberOfColumns { return _numCols; }
- (SEL)doubleAction { return _doubleAction; }
- (void)setDoubleAction:(SEL)action { _doubleAction = action; }

- (NSCell *)cellAtRow:(NSInteger)row column:(NSInteger)column
{
    if (row < 0 || column < 0 || row >= _numRows || column >= _numCols) return nil;
    if (![_cells isKindOfClass:[NSArray class]]) return nil;
    NSUInteger index = (NSUInteger)row * (NSUInteger)_numCols + (NSUInteger)column;
    return index < [_cells count] ? _cells[index] : nil;
}

- (NSCell *)selectedCell { return _selectedCell; }
- (NSInteger)selectedRow { return _selectedRow; }
- (NSInteger)selectedColumn { return _selectedCol; }

- (BOOL)allowsEmptySelection
{
    NSNumber *value = objc_getAssociatedObject(self, NSMatrixAllowsEmptySelectionKey);
    return value != nil ? value.boolValue : _mFlags.allowEmptySel != 0;
}

- (void)setAllowsEmptySelection:(BOOL)allowsEmptySelection
{
    BOOL value = allowsEmptySelection ? YES : NO;
    _mFlags.allowEmptySel = value ? 1U : 0U;
    objc_setAssociatedObject(self, NSMatrixAllowsEmptySelectionKey, @(value),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (NSArray *)selectedCells
{
    NSArray *cells = objc_getAssociatedObject(self, NSMatrixSelectedCellsKey);
    if (cells != nil) return cells;
    return _selectedCell ? @[_selectedCell] : @[];
}

- (void)pears_setSelection:(NSArray *)selection anchor:(NSCell *)anchor
{
    NSArray *previous = [self selectedCells];
    for (NSCell *cell in previous) {
        if (![selection containsObject:cell]) [cell setHighlighted:NO];
    }
    for (NSCell *cell in selection) [cell setHighlighted:YES];
    NSArray *stored = [selection copy];
    objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, stored,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (anchor != nil && [_cells containsObject:anchor])
        _selectedCell = anchor;
    else
        _selectedCell = stored.lastObject;
    if (_selectedCell != nil) {
        NSUInteger index = [_cells indexOfObject:_selectedCell];
        if (index != NSNotFound && _numCols > 0) {
            _selectedRow = (NSInteger)(index / (NSUInteger)_numCols);
            _selectedCol = (NSInteger)(index % (NSUInteger)_numCols);
        } else {
            _selectedRow = -1;
            _selectedCol = -1;
        }
    } else {
        _selectedRow = -1;
        _selectedCol = -1;
    }
    [self setNeedsDisplay:YES];
}

- (void)pears_refreshSelection:(NSArray *)candidates anchor:(NSCell *)anchor
{
    NSMutableArray *kept = [NSMutableArray arrayWithCapacity:candidates.count];
    for (NSCell *cell in candidates) {
        if ([_cells containsObject:cell] && ![kept containsObject:cell])
            [kept addObject:cell];
    }
    if (anchor != nil && ![_cells containsObject:anchor])
        anchor = kept.lastObject;
    [self pears_setSelection:kept anchor:anchor];
}

- (void)selectCellAtRow:(NSInteger)row column:(NSInteger)column
{
    NSCell *cell = [self cellAtRow:row column:column];
    if (!cell) return;
    BOOL toggle = _mFlags.listMode && [[self selectedCells] containsObject:cell];
    if (_mFlags.listMode && toggle && self.allowsEmptySelection) {
        NSMutableArray *remaining = [[self selectedCells] mutableCopy];
        [remaining removeObject:cell];
        NSCell *anchor = _selectedCell == cell ? remaining.lastObject : _selectedCell;
        [self pears_setSelection:remaining anchor:anchor];
        return;
    }
    if (_mFlags.listMode) {
        NSMutableArray *selection = [[self selectedCells] mutableCopy];
        if (![selection containsObject:cell]) [selection addObject:cell];
        [self pears_setSelection:selection anchor:cell];
        return;
    }
    [self pears_setSelection:@[cell] anchor:cell];
    objc_setAssociatedObject(self, NSMatrixAnchorKey, @((row * _numCols) + column),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)setSelectionFrom:(NSInteger)from to:(NSInteger)to anchor:(NSInteger)anchor
                 highlight:(BOOL)highlight
{
    if (_numRows <= 0 || _numCols <= 0 ||
        _numRows > NSIntegerMax / _numCols) return;
    NSInteger cellCount = _numRows * _numCols;
    if (from < 0 || to < 0 || anchor < 0 || from >= cellCount || to >= cellCount ||
        anchor >= cellCount || _numCols <= 0) return;

    NSInteger first = from < to ? from : to;
    NSInteger last = from < to ? to : from;
    NSMutableArray *selection = [NSMutableArray arrayWithCapacity:(NSUInteger)(last - first + 1)];
    for (NSInteger index = first; index <= last; index++) {
        NSCell *cell = _cells[(NSUInteger)index];
        if (cell) [selection addObject:cell];
    }
    if (selection.count == 0) return;
    NSCell *anchorCell = _cells[(NSUInteger)anchor];
    NSArray *previousSelection = [self selectedCells];
    for (NSCell *cell in previousSelection) {
        if (![selection containsObject:cell]) [cell setHighlighted:NO];
    }
    for (NSCell *cell in selection) [cell setHighlighted:highlight];
    objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, [selection copy],
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    _selectedCell = anchorCell;
    _selectedRow = anchor / _numCols;
    _selectedCol = anchor % _numCols;
    objc_setAssociatedObject(self, NSMatrixAnchorKey, @(anchor),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)deselectSelectedCell
{
    if (!self.allowsEmptySelection) return;
    [self deselectAllCells];
}

- (void)deselectAllCells
{
    [self pears_setSelection:@[] anchor:nil];
    objc_setAssociatedObject(self, NSMatrixAnchorKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (BOOL)isSelectionByRect { return _mFlags.selectionByRect != 0; }
- (void)setSelectionByRect:(BOOL)value { _mFlags.selectionByRect = value ? 1U : 0U; }

- (Class)cellClass { return _cellClass; }

- (void)setCellClass:(Class)cellClass
{
    if (!cellClass || ![cellClass isSubclassOfClass:[NSCell class]] || cellClass == _cellClass) return;
    NSMutableArray *replacement = [NSMutableArray arrayWithCapacity:(NSUInteger)_numRows * (NSUInteger)_numCols];
    for (NSInteger index = 0; index < _numRows * _numCols; index++) {
        id cell = [[cellClass alloc] init];
        if (!cell) return;
        if ([cell respondsToSelector:@selector(setControlView:)])
            [cell setControlView:self];
        [replacement addObject:cell];
    }
    for (NSCell *cell in [self selectedCells]) [cell setHighlighted:NO];
    _cellClass = cellClass;
    _cells = replacement;
    _selectedCell = nil;
    _selectedRow = -1;
    _selectedCol = -1;
    objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, NSMatrixAnchorKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSCell *)prototype { return _protoCell; }

- (void)setPrototype:(NSCell *)prototype
{
    if (prototype && ![prototype isKindOfClass:[NSCell class]]) return;
    _protoCell = [prototype copy];
}

- (NSCell *)pears_newCell
{
    Class cellClass = _cellClass ?: [NSCell class];
    NSCell *cell = _protoCell ? [_protoCell copy] : [[cellClass alloc] init];
    if ([cell respondsToSelector:@selector(setControlView:)])
        [cell setControlView:self];
    return cell;
}

- (void)putCell:(NSCell *)cell atRow:(NSInteger)row column:(NSInteger)column
{
    if (!cell || row < 0 || column < 0 || row >= _numRows || column >= _numCols) return;
    NSUInteger index = (NSUInteger)row * (NSUInteger)_numCols + (NSUInteger)column;
    if ([_cells count] <= index) return;
    NSArray *selection = [[self selectedCells] copy];
    NSCell *anchor = _selectedCell;
    NSCell *old = _cells[index];
    if (old == cell) return;
    if ([old respondsToSelector:@selector(setControlView:)]) [old setControlView:nil];
    if ([cell respondsToSelector:@selector(setControlView:)]) [cell setControlView:self];
    NSMutableArray *next = [_cells mutableCopy];
    next[index] = cell;
    _cells = next;
    [self pears_refreshSelection:selection anchor:anchor];
    [self setNeedsDisplay:YES];
}

- (void)addRow { [self insertRow:_numRows]; }
- (void)addColumn { [self insertColumn:_numCols]; }
- (void)addRowWithCells:(NSArray *)cells { [self insertRow:_numRows withCells:cells]; }
- (void)addColumnWithCells:(NSArray *)cells { [self insertColumn:_numCols withCells:cells]; }

- (void)insertRow:(NSInteger)row
{
    [self insertRow:row withCells:nil];
}

- (void)insertRow:(NSInteger)row withCells:(NSArray *)cells
{
    if (row < 0 || row > _numRows) return;
    if (_numCols == 0 && cells.count > 0) _numCols = (NSInteger)cells.count;
    if (_numCols == 0) return;
    NSArray *selection = [[self selectedCells] copy];
    NSCell *anchor = _selectedCell;
    NSMutableArray *next = [_cells mutableCopy];
    if (next == nil) next = [NSMutableArray array];
    for (NSInteger col = 0; col < _numCols; col++) {
        NSCell *cell = col < (NSInteger)cells.count ? cells[(NSUInteger)col] : [self pears_newCell];
        if (!cell) return;
        if ([cell respondsToSelector:@selector(setControlView:)])
            [cell setControlView:self];
        [next insertObject:cell atIndex:(NSUInteger)(row * _numCols + col)];
    }
    _cells = next;
    _numRows++;
    _mFlags.cellSizeNeedsAutorecalc = 1;
    [self pears_refreshSelection:selection anchor:anchor];
    [self setNeedsDisplay:YES];
}

- (void)insertColumn:(NSInteger)column
{
    [self insertColumn:column withCells:nil];
}

- (void)insertColumn:(NSInteger)column withCells:(NSArray *)cells
{
    if (column < 0 || column > _numCols || _numRows <= 0) return;
    NSArray *selection = [[self selectedCells] copy];
    NSCell *anchor = _selectedCell;
    NSMutableArray *next = [NSMutableArray arrayWithCapacity:(NSUInteger)_numRows * (NSUInteger)(_numCols + 1)];
    for (NSInteger row = 0; row < _numRows; row++) {
        for (NSInteger col = 0; col <= _numCols; col++) {
            if (col == column) {
                NSCell *cell = row < (NSInteger)cells.count ? cells[(NSUInteger)row] : [self pears_newCell];
                if (!cell) return;
                if ([cell respondsToSelector:@selector(setControlView:)])
                    [cell setControlView:self];
                [next addObject:cell];
            } else {
                NSInteger sourceCol = col < column ? col : col - 1;
                NSCell *cell = [self cellAtRow:row column:sourceCol];
                if (!cell) return;
                [next addObject:cell];
            }
        }
    }
    _cells = next;
    _numCols++;
    _mFlags.cellSizeNeedsAutorecalc = 1;
    [self pears_refreshSelection:selection anchor:anchor];
    [self setNeedsDisplay:YES];
}

- (void)removeRow:(NSInteger)row
{
    if (row < 0 || row >= _numRows || _numCols <= 0) return;
    NSArray *selection = [[self selectedCells] copy];
    NSCell *anchor = _selectedCell;
    NSMutableArray *next = [_cells mutableCopy];
    NSUInteger start = (NSUInteger)row * (NSUInteger)_numCols;
    for (NSInteger col = 0; col < _numCols; col++) {
        NSCell *cell = next[start];
        if ([cell respondsToSelector:@selector(setControlView:)]) [cell setControlView:nil];
        [next removeObjectAtIndex:start];
    }
    _cells = next;
    _numRows--;
    _mFlags.cellSizeNeedsAutorecalc = 1;
    [self pears_refreshSelection:selection anchor:anchor];
    [self setNeedsDisplay:YES];
}

- (void)removeColumn:(NSInteger)column
{
    if (column < 0 || column >= _numCols || _numRows <= 0) return;
    NSArray *selection = [[self selectedCells] copy];
    NSCell *anchor = _selectedCell;
    NSMutableArray *next = [NSMutableArray arrayWithCapacity:(NSUInteger)_numRows * (NSUInteger)(_numCols - 1)];
    NSMutableArray *removed = [NSMutableArray arrayWithCapacity:(NSUInteger)_numRows];
    for (NSInteger row = 0; row < _numRows; row++) {
        for (NSInteger col = 0; col < _numCols; col++) {
            NSCell *cell = [self cellAtRow:row column:col];
            if (!cell) return;
            if (col == column) {
                [removed addObject:cell];
                continue;
            }
            [next addObject:cell];
        }
    }
    for (NSCell *cell in removed)
        if ([cell respondsToSelector:@selector(setControlView:)]) [cell setControlView:nil];
    _cells = next;
    _numCols--;
    _mFlags.cellSizeNeedsAutorecalc = 1;
    if (_numCols == 0) {
        for (NSCell *cell in selection) [cell setHighlighted:NO];
        _selectedCell = nil;
        _selectedRow = -1;
        _selectedCol = -1;
        objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else {
        [self pears_refreshSelection:selection anchor:anchor];
    }
    [self setNeedsDisplay:YES];
}

- (void)renewRows:(NSInteger)rows columns:(NSInteger)columns
{
    if (rows < 0 || columns < 0) return;
    if (columns != 0 && rows > NSIntegerMax / columns) return;
    NSMutableArray *cells = [NSMutableArray arrayWithCapacity:(NSUInteger)rows * (NSUInteger)columns];
    for (NSInteger row = 0; row < rows; row++) {
        for (NSInteger column = 0; column < columns; column++) {
            id cell = (row < _numRows && column < _numCols)
             ? [self cellAtRow:row column:column] : [self pears_newCell];
            if (!cell) return;
            [cells addObject:cell];
        }
    }
    NSArray *selection = [[self selectedCells] copy];
    NSCell *anchor = _selectedCell;
    for (NSCell *cell in _cells) {
        if (![cells containsObject:cell] &&
            [cell respondsToSelector:@selector(setControlView:)])
            [cell setControlView:nil];
    }
    _cells = cells;
    _numRows = rows;
    _numCols = columns;
    if (_numRows == 0 || _numCols == 0) {
        for (NSCell *cell in selection) [cell setHighlighted:NO];
        _selectedCell = nil;
        _selectedRow = -1;
        _selectedCol = -1;
        objc_setAssociatedObject(self, NSMatrixSelectedCellsKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else {
        [self pears_refreshSelection:selection anchor:anchor];
    }
    _mFlags.cellSizeNeedsAutorecalc = 1;
    [self setNeedsDisplay:YES];
}

- (void)pears_moveByRowDelta:(NSInteger)rowDelta columnDelta:(NSInteger)columnDelta
                      extend:(BOOL)extend
{
    if (_numRows <= 0 || _numCols <= 0) return;
    NSInteger row = _selectedRow;
    NSInteger col = _selectedCol;
    if (row < 0 || col < 0 || row >= _numRows || col >= _numCols) {
        row = 0;
        col = 0;
    } else {
        row += rowDelta;
        col += columnDelta;
    }
    if (row < 0) row = 0;
    if (row >= _numRows) row = _numRows - 1;
    if (col < 0) col = 0;
    if (col >= _numCols) col = _numCols - 1;
    NSInteger targetIndex = row * _numCols + col;
    NSNumber *anchorValue = objc_getAssociatedObject(self, NSMatrixAnchorKey);
    NSInteger anchorIndex = anchorValue != nil ? anchorValue.integerValue :
        ((_selectedRow >= 0 && _selectedCol >= 0) ? _selectedRow * _numCols + _selectedCol : targetIndex);
    if (anchorIndex < 0 || anchorIndex >= _numRows * _numCols) anchorIndex = targetIndex;
    if (extend && _mFlags.listMode) {
        [self setSelectionFrom:anchorIndex to:targetIndex anchor:targetIndex highlight:YES];
        return;
    }
    NSCell *cell = [self cellAtRow:row column:col];
    if (!cell) return;
    [self pears_setSelection:@[cell] anchor:cell];
    objc_setAssociatedObject(self, NSMatrixAnchorKey, @(targetIndex),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)moveUp:(id)sender
{
    BOOL extend = PearsNSMatrixEventExtendsSelection(sender);
    [self pears_moveByRowDelta:-1 columnDelta:0 extend:extend];
}

- (void)moveDown:(id)sender
{
    BOOL extend = PearsNSMatrixEventExtendsSelection(sender);
    [self pears_moveByRowDelta:1 columnDelta:0 extend:extend];
}

- (void)moveLeft:(id)sender
{
    BOOL extend = PearsNSMatrixEventExtendsSelection(sender);
    [self pears_moveByRowDelta:0 columnDelta:-1 extend:extend];
}

- (void)moveRight:(id)sender
{
    BOOL extend = PearsNSMatrixEventExtendsSelection(sender);
    [self pears_moveByRowDelta:0 columnDelta:1 extend:extend];
}

- (void)keyDown:(id)event
{
    NSEvent *keyEvent = [event isKindOfClass:[NSEvent class]] ? (NSEvent *)event : nil;
    if (keyEvent == nil) {
        [super keyDown:event];
        return;
    }
    switch (keyEvent.keyCode) {
        case 126: [self moveUp:keyEvent]; return;
        case 125: [self moveDown:keyEvent]; return;
        case 123: [self moveLeft:keyEvent]; return;
        case 124: [self moveRight:keyEvent]; return;
        case 36:
        case 76: {
            SEL action = self.action;
            if (action != NULL) (void)[self sendAction:action to:self.target];
            return;
        }
        case 49:
            if (_selectedCell != nil) {
                [self selectCellAtRow:_selectedRow column:_selectedCol];
                if (self.action != NULL)
                    (void)[self sendAction:self.action to:self.target];
            }
            return;
        case 48: {
            if (!_mFlags.tabKeyTraversesCells) {
                [super keyDown:event];
                return;
            }
            NSInteger count = _numRows * _numCols;
            if (count <= 0) return;
            NSInteger index = _selectedRow < 0 || _selectedCol < 0
                ? 0 : _selectedRow * _numCols + _selectedCol + 1;
            if ((keyEvent.modifierFlags & NSEventModifierFlagShift) != 0)
                index = _selectedRow < 0 || _selectedCol < 0
                    ? count - 1 : _selectedRow * _numCols + _selectedCol - 1;
            if (index < 0) index = count - 1;
            if (index >= count) index = 0;
            NSInteger row = index / _numCols;
            NSInteger column = index % _numCols;
            [self selectCellAtRow:row column:column];
            return;
        }
        default:
            break;
    }
    if (_mFlags.allowsIncrementalSearching &&
        keyEvent.charactersIgnoringModifiers.length == 1) {
        NSString *prefix = keyEvent.charactersIgnoringModifiers.lowercaseString;
        for (NSInteger index = 0; index < _numRows * _numCols; index++) {
            NSCell *cell = _cells[(NSUInteger)index];
            NSString *title = cell.title.lowercaseString;
            if ([title hasPrefix:prefix]) {
                NSUInteger cellIndex = (NSUInteger)index;
                NSInteger row = (NSInteger)(cellIndex / (NSUInteger)_numCols);
                NSInteger col = (NSInteger)(cellIndex % (NSUInteger)_numCols);
                [self pears_setSelection:@[cell] anchor:cell];
                objc_setAssociatedObject(self, NSMatrixAnchorKey, @(index),
                                         OBJC_ASSOCIATION_RETAIN_NONATOMIC);
                (void)row;
                (void)col;
                return;
            }
        }
    }
    [super keyDown:event];
}

- (void)mouseDown:(id)event
{
    if (![event isKindOfClass:[NSEvent class]]) {
        [super mouseDown:event];
        return;
    }
    NSEvent *mouseEvent = (NSEvent *)event;
    NSPoint point = self.window != nil ?
        [self convertPoint:mouseEvent.locationInWindow fromView:nil] : mouseEvent.locationInWindow;
    NSInteger row = -1;
    NSInteger column = -1;
    if (![self getRow:&row column:&column forPoint:point]) return;
    NSInteger index = row * _numCols + column;
    NSCell *cell = [self cellAtRow:row column:column];
    if (!cell) return;
    BOOL shift = (mouseEvent.modifierFlags & NSEventModifierFlagShift) != 0;
    BOOL command = (mouseEvent.modifierFlags & NSEventModifierFlagCommand) != 0;
    if (shift && _mFlags.listMode) {
        NSNumber *anchor = objc_getAssociatedObject(self, NSMatrixAnchorKey);
        NSInteger anchorIndex = anchor != nil ? anchor.integerValue : index;
        [self setSelectionFrom:anchorIndex to:index anchor:index highlight:YES];
    } else if (!command && !_mFlags.listMode) {
        [self pears_setSelection:@[cell] anchor:cell];
        objc_setAssociatedObject(self, NSMatrixAnchorKey, @(index),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else {
        [self selectCellAtRow:row column:column];
        objc_setAssociatedObject(self, NSMatrixAnchorKey, @(index),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    NSPoint previousPoint = point;
    BOOL tracking = [cell respondsToSelector:@selector(startTrackingAt:inView:)] &&
        [cell startTrackingAt:point inView:self];
    BOOL mouseIsUp = NO;
    NSApplication *application = NSApp;
    NSEventMask trackingMask = (1ULL << NSEventTypeLeftMouseDragged) |
        (1ULL << NSEventTypeLeftMouseUp);
    while (tracking && application != nil && self.window != nil && !mouseIsUp) {
        NSEvent *next = [application nextEventMatchingMask:trackingMask
            untilDate:nil inMode:@"NSDefaultRunLoopMode" dequeue:YES];
        if (next == nil) break;
        mouseIsUp = next.type == NSEventTypeLeftMouseUp;
        NSPoint nextPoint = [self convertPoint:next.locationInWindow fromView:nil];
        NSInteger nextRow = -1;
        NSInteger nextColumn = -1;
        BOOL inside = [self getRow:&nextRow column:&nextColumn forPoint:nextPoint];
        if (inside) {
            NSInteger nextIndex = nextRow * _numCols + nextColumn;
            NSCell *nextCell = [self cellAtRow:nextRow column:nextColumn];
            if (_mFlags.listMode) {
                NSNumber *anchor = objc_getAssociatedObject(self, NSMatrixAnchorKey);
                NSInteger anchorIndex = anchor != nil ? anchor.integerValue : index;
                [self setSelectionFrom:anchorIndex to:nextIndex anchor:nextIndex highlight:YES];
            } else if (nextCell != nil) {
                [self pears_setSelection:@[nextCell] anchor:nextCell];
            }
        }
        if ([cell respondsToSelector:@selector(continueTracking:at:inView:)])
            tracking = [cell continueTracking:previousPoint at:nextPoint inView:self];
        previousPoint = nextPoint;
    }
    if ([cell respondsToSelector:@selector(stopTracking:at:inView:mouseIsUp:)])
        [cell stopTracking:previousPoint at:previousPoint inView:self mouseIsUp:mouseIsUp];
    SEL action = (mouseEvent.clickCount >= 2 && _doubleAction != NULL) ? _doubleAction : self.action;
    if (action != NULL) (void)[self sendAction:action to:self.target];
}

- (void)drawRect:(NSRect)dirtyRect
{
    if ([NSGraphicsContext currentContext].CGContext == NULL) return;
    if (_mFlags.drawsBackground) {
        NSColor *background = _matrixBackgroundColor;
        if (background != nil) [background set];
        else [[NSColor controlBackgroundColor] set];
        NSRectFill(self.bounds);
    }
    for (NSInteger row = 0; row < _numRows; row++) {
        for (NSInteger column = 0; column < _numCols; column++) {
            NSRect frame = [self cellFrameAtRow:row column:column];
            if (!NSIntersectsRect(frame, dirtyRect)) continue;
            NSCell *cell = [self cellAtRow:row column:column];
            if ([cell respondsToSelector:@selector(drawWithFrame:inView:)]) {
                void (*draw)(id, SEL, NSRect, id) = (void (*)(id, SEL, NSRect, id))objc_msgSend;
                draw(cell, @selector(drawWithFrame:inView:), frame, self);
            }
        }
    }
}

@end
