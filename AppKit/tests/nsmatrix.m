// SPDX-License-Identifier: MIT
#import <AppKit/NSMatrix.h>
#import <AppKit/NSCell.h>

int main(void) {
    NSMatrix *invalidMode = [[NSMatrix alloc] initWithFrame:NSMakeRect(0, 0, 1, 1)
                                                        mode:3
                                                   cellClass:[NSCell class]
                                               numberOfRows:1
                                            numberOfColumns:1];
    if (invalidMode) return 13;
    NSMatrix *matrix = [[NSMatrix alloc] initWithFrame:NSMakeRect(0, 0, 80, 40)
                                                  mode:0
                                             cellClass:[NSCell class]
                                         numberOfRows:2
                                      numberOfColumns:3];
    if (!matrix || matrix.numberOfRows != 2 || matrix.numberOfColumns != 3) return 1;
    if (matrix.mode != NSRadioModeMatrix) return 14;
    matrix.mode = NSHighlightModeMatrix;
    if (matrix.mode != NSHighlightModeMatrix) return 15;
    matrix.mode = NSListModeMatrix;
    if (matrix.mode != NSListModeMatrix) return 16;
    matrix.mode = NSRadioModeMatrix;
    if (matrix.mode != NSRadioModeMatrix) return 17;
    matrix.mode = (NSMatrixMode)3;
    if (matrix.mode != NSRadioModeMatrix) return 18;
    if (![matrix cellAtRow:1 column:2] || [matrix cellAtRow:2 column:0]) return 2;
    if (matrix.selectedCell || matrix.selectedRow != -1 || matrix.selectedColumn != -1) return 3;
    [matrix selectCellAtRow:1 column:2];
    if (matrix.selectedCell != [matrix cellAtRow:1 column:2] || matrix.selectedRow != 1 || matrix.selectedColumn != 2) return 8;
    if ([matrix.selectedCells count] != 1 || [matrix.selectedCells objectAtIndex:0] != matrix.selectedCell) return 9;
    [matrix setSelectionFrom:1 to:4 anchor:3 highlight:YES];
    if ([matrix.selectedCells count] != 4 || matrix.selectedCell != [matrix cellAtRow:1 column:0] ||
        matrix.selectedRow != 1 || matrix.selectedColumn != 0) return 19;
    for (NSCell *cell in matrix.selectedCells) if (!cell.isHighlighted) return 22;
    if ([matrix.selectedCells objectAtIndex:0] != [matrix cellAtRow:0 column:1] ||
        [matrix.selectedCells objectAtIndex:3] != [matrix cellAtRow:1 column:1]) return 20;
    [matrix setSelectionFrom:-1 to:4 anchor:3 highlight:NO];
    if ([matrix.selectedCells count] != 4 || matrix.selectedRow != 1 || matrix.selectedColumn != 0) return 21;
    for (NSCell *cell in matrix.selectedCells) if (!cell.isHighlighted) return 26;
    [matrix setSelectionFrom:1 to:4 anchor:3 highlight:NO];
    for (NSCell *cell in matrix.selectedCells) if (cell.isHighlighted) return 23;
    [matrix selectCellAtRow:1 column:2];
    if (matrix.selectedRow != 1 || matrix.selectedColumn != 2 || [matrix.selectedCells count] != 1) return 10;
    if (![matrix.selectedCell isHighlighted]) return 24;
    [matrix deselectSelectedCell];
    if (!matrix.selectedCell) return 11;
    matrix.allowsEmptySelection = YES;
    [matrix deselectSelectedCell];
    if (matrix.selectedCell || matrix.selectedRow != -1 || matrix.selectedColumn != -1) return 12;
    if ([matrix cellAtRow:1 column:0].isHighlighted) return 25;
    matrix.selectionByRect = YES;
    if (!matrix.isSelectionByRect) return 4;
    [matrix renewRows:1 columns:2];
    if (matrix.numberOfRows != 1 || matrix.numberOfColumns != 2 || [matrix cellAtRow:0 column:1] == nil) return 5;
    NSCell *prototype = [[NSCell alloc] init];
    matrix.prototype = prototype;
    if (!matrix.prototype || matrix.prototype == prototype) return 6;
    matrix.cellClass = [NSCell class];
    if (matrix.cellClass != [NSCell class] || matrix.numberOfRows != 1 || matrix.numberOfColumns != 2) return 7;
    return 0;
}
