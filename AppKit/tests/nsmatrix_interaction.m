// SPDX-License-Identifier: MIT
// Cross-build/link fixture for NSMatrix geometry, selection, and mutation.
#import <AppKit/NSMatrix.h>
#import <AppKit/NSCell.h>

int main(void)
{
    NSMatrix *matrix = [[NSMatrix alloc] initWithFrame:NSMakeRect(0.0, 0.0, 105.0, 50.0)
        mode:NSListModeMatrix cellClass:[NSCell class]
        numberOfRows:2 numberOfColumns:2];
    if (matrix == nil || matrix.numberOfRows != 2 || matrix.numberOfColumns != 2)
        return 1;
    [matrix setDoubleAction:@selector(description)];
    if (matrix.doubleAction != @selector(description))
        return 15;
    [matrix setCellSize:NSMakeSize(40.0, 20.0)];
    [matrix setIntercellSpacing:NSMakeSize(5.0, 5.0)];

    NSRect frame = [matrix cellFrameAtRow:1 column:1];
    if (frame.origin.x != 45.0 || frame.origin.y != 25.0 ||
        frame.size.width != 40.0 || frame.size.height != 20.0)
        return 2;

    NSInteger row = -1;
    NSInteger column = -1;
    if (![matrix getRow:&row column:&column forPoint:NSMakePoint(50.0, 30.0)] ||
        row != 1 || column != 1)
        return 3;
    if ([matrix getRow:&row column:&column forPoint:NSMakePoint(42.0, 30.0)])
        return 4;

    [matrix selectCellAtRow:0 column:1];
    if (matrix.selectedRow != 0 || matrix.selectedColumn != 1 ||
        matrix.selectedCell != [matrix cellAtRow:0 column:1])
        return 5;
    [matrix setAllowsEmptySelection:YES];
    [matrix selectCellAtRow:1 column:0];
    if (matrix.selectedCells.count != 2)
        return 6;
    [matrix selectCellAtRow:1 column:0];
    if (matrix.selectedCells.count != 1 ||
        matrix.selectedCell != [matrix cellAtRow:0 column:1])
        return 7;

    [matrix setSelectionFrom:0 to:3 anchor:2 highlight:YES];
    if (matrix.selectedCells.count != 4 ||
        matrix.selectedRow != 1 || matrix.selectedColumn != 0)
        return 8;

    NSCell *replacement = [[NSCell alloc] initTextCell:@"Replaced"];
    NSCell *row0col0 = [matrix cellAtRow:0 column:0];
    NSCell *row0col1 = [matrix cellAtRow:0 column:1];
    NSCell *row1col0 = [matrix cellAtRow:1 column:0];
    [matrix putCell:replacement atRow:1 column:1];
    if ([matrix cellAtRow:1 column:1] != replacement)
        return 9;

    [matrix insertRow:1];
    if (matrix.numberOfRows != 3 ||
        [matrix cellAtRow:1 column:0] == nil ||
        [matrix cellAtRow:2 column:1] != replacement)
        return 10;
    [matrix removeRow:1];
    if (matrix.numberOfRows != 2 ||
        [matrix cellAtRow:1 column:1] != replacement)
        return 11;

    [matrix insertColumn:1];
    if (matrix.numberOfColumns != 3 ||
        [matrix cellAtRow:0 column:0] != row0col0 ||
        [matrix cellAtRow:0 column:2] != row0col1 ||
        [matrix cellAtRow:1 column:0] != row1col0 ||
        [matrix cellAtRow:1 column:2] != replacement)
        return 12;
    [matrix removeColumn:1];
    if (matrix.numberOfColumns != 2 ||
        [matrix cellAtRow:0 column:1] != row0col1 ||
        [matrix cellAtRow:1 column:1] != replacement)
        return 13;

    [matrix renewRows:3 columns:1];
    if (matrix.numberOfRows != 3 || matrix.numberOfColumns != 1 ||
        [matrix cellAtRow:1 column:0] != row1col0)
        return 14;
    return 0;
}
