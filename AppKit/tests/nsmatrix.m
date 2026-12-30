// SPDX-License-Identifier: MIT
#import <AppKit/NSMatrix.h>
#import <AppKit/NSCell.h>

int main(void) {
    NSMatrix *matrix = [[NSMatrix alloc] initWithFrame:NSMakeRect(0, 0, 80, 40)
                                                  mode:0
                                             cellClass:[NSCell class]
                                         numberOfRows:2
                                      numberOfColumns:3];
    if (!matrix || matrix.numberOfRows != 2 || matrix.numberOfColumns != 3) return 1;
    if (![matrix cellAtRow:1 column:2] || [matrix cellAtRow:2 column:0]) return 2;
    if (matrix.selectedCell || matrix.selectedRow != -1 || matrix.selectedColumn != -1) return 3;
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
