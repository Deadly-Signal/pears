// SPDX-License-Identifier: MIT
#import <AppKit/NSGridView.h>
#import <assert.h>
#import <math.h>

@interface NSGridCell (PearsGridMergeFixture)
- (NSRect)_findMergeBounds;
- (NSGridCell *)_findMergeTail;
- (void)set_headOfMergedCell:(NSGridCell *)cell;
@end

@interface NSGridView (PearsGridMergeBoundsFixture)
- (signed char)_expandMergeBounds:(NSRect *)bounds ifNeededForCell:(NSGridCell *)cell;
- (signed char)_expandMergeBounds:(NSRect *)bounds ifNeededForRow:(NSGridRow *)row;
- (signed char)_expandMergeBounds:(NSRect *)bounds ifNeededForColumnAtIndex:(long long)index;
@end

int main(void)
{
    NSGridView *grid = [NSGridView gridViewWithNumberOfColumns:2 rows:2];
    assert(grid.numberOfRows == 2 && grid.numberOfColumns == 2);
    assert([grid cellAtColumnIndex:0 rowIndex:0] != nil);
    NSGridCell *emptyCell = [grid cellAtColumnIndex:0 rowIndex:0];
    emptyCell.customPlacementConstraints = @[];
    assert(emptyCell.customPlacementConstraints.count == 0);
    emptyCell.xPlacement = 1;
    emptyCell.yPlacement = 1;
    emptyCell.rowAlignment = 3;
    assert(emptyCell.xPlacement == 1 && emptyCell.yPlacement == 1 &&
           emptyCell.rowAlignment == 3);
    assert([grid cellAtColumnIndex:-1 rowIndex:0] == nil);
    assert([grid cellAtColumnIndex:0 rowIndex:-1] == nil);
    assert([grid cellAtColumnIndex:2 rowIndex:0] == nil);
    assert([grid cellAtColumnIndex:0 rowIndex:2] == nil);
    NSView *view = [[NSView alloc] initWithFrame:NSZeroRect];
    NSGridRow *row = [grid insertRowAtIndex:1 withViews:@[view]];
    assert(row != nil && grid.numberOfRows == 3);
    assert([grid cellAtColumnIndex:0 rowIndex:1].contentView == view);
    assert([grid cellForView:view] == [grid cellAtColumnIndex:0 rowIndex:1]);
    [grid removeRowAtIndex:1];
    assert(grid.numberOfRows == 2 && [grid cellForView:view] == nil);

    NSView *ownedView = [[NSView alloc] initWithFrame:NSZeroRect];
    NSGridView *ownership = [NSGridView gridViewWithViews:@[@[ownedView, ownedView]]];
    assert([ownership cellForView:ownedView] ==
           [ownership cellAtColumnIndex:0 rowIndex:0]);
    NSGridCell *originalOwnedCell = [ownership cellForView:ownedView];
    [ownership insertRowAtIndex:1 withViews:@[ownedView]];
    assert([ownership cellForView:ownedView] == originalOwnedCell);
    assert(originalOwnedCell.contentView == ownedView &&
           ownedView.superview == ownership);
    [ownedView removeFromSuperview];
    assert([ownership cellForView:ownedView] == nil);
    assert([ownership cellAtColumnIndex:0 rowIndex:0].contentView == nil);

    NSGridView *shifting = [NSGridView gridViewWithNumberOfColumns:2 rows:2];
    NSGridCell *shiftedRowCell = [shifting cellAtColumnIndex:1 rowIndex:1];
    [shifting insertRowAtIndex:0 withViews:@[]];
    assert(shiftedRowCell.yPlacement == 2);
    NSGridRow *lastRow = [shifting rowAtIndex:2];
    [shifting removeRowAtIndex:0];
    assert([shifting indexOfRow:lastRow] == 1);
    assert(shiftedRowCell.yPlacement == 1);
    NSGridCell *shiftedColumnCell = [shifting cellAtColumnIndex:1 rowIndex:1];
    [shifting insertColumnAtIndex:0 withViews:@[]];
    assert(shiftedColumnCell.xPlacement == 2);
    NSGridColumn *lastColumn = [shifting columnAtIndex:2];
    [shifting removeColumnAtIndex:0];
    assert([shifting indexOfColumn:lastColumn] == 1);
    assert(shiftedColumnCell.xPlacement == 1);

    NSGridView *moving = [NSGridView gridViewWithNumberOfColumns:3 rows:3];
    NSGridRow *movingRow = [moving rowAtIndex:0];
    NSGridColumn *movingColumn = [moving columnAtIndex:0];
    NSGridCell *movingCell = [moving cellAtColumnIndex:0 rowIndex:0];
    [moving moveRowAtIndex:0 toIndex:2];
    assert([moving rowAtIndex:2] == movingRow);
    assert([moving cellAtColumnIndex:0 rowIndex:2] == movingCell);
    assert(movingCell.yPlacement == 2);
    assert([moving indexOfRow:movingRow] == 2);
    [moving moveColumnAtIndex:0 toIndex:2];
    assert([moving columnAtIndex:2] == movingColumn);
    assert([moving cellAtColumnIndex:2 rowIndex:2] == movingCell);
    assert(movingCell.xPlacement == 2);
    assert([moving indexOfColumn:movingColumn] == 2);
    [moving moveRowAtIndex:-1 toIndex:0];
    [moving moveColumnAtIndex:0 toIndex:3];
    assert([moving rowAtIndex:2] == movingRow &&
           [moving columnAtIndex:2] == movingColumn);

    NSView *wide = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 7, 20)];
    NSView *automatic = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 8, 10)];
    NSGridView *sized = [NSGridView gridViewWithViews:@[@[wide, automatic]]];
    [sized setFrameSize:NSMakeSize(100, 100)];
    [sized columnAtIndex:0].width = 30;
    [sized columnAtIndex:0].leadingPadding = 2;
    [sized columnAtIndex:0].trailingPadding = 3;
    [sized columnAtIndex:1].leadingPadding = 1;
    [sized columnAtIndex:1].trailingPadding = 1;
    [sized rowAtIndex:0].height = 20;
    [sized rowAtIndex:0].topPadding = 1;
    [sized rowAtIndex:0].bottomPadding = 4;
    sized.columnSpacing = 5;
    sized.rowSpacing = 3;
    NSRect wideFrame = wide.frame;
    NSRect automaticFrame = automatic.frame;
    assert(fabs(wideFrame.size.width - 30) < 0.001);
    assert(fabs(wideFrame.size.height - 20) < 0.001);
    assert(fabs(automaticFrame.size.width - 8) < 0.001);
    assert(fabs(automaticFrame.size.height - 10) < 0.001);
    assert(fabs(automaticFrame.origin.x - wideFrame.origin.x - wideFrame.size.width - 9) < 0.001);
    // Track sizing changes invalidate and immediately recompute merged and
    // unmerged content placement without changing grid identity.
    [sized columnAtIndex:1].width = 12;
    assert(fabs(automatic.frame.size.width - 12) < 0.001);
    [sized columnAtIndex:0].hidden = YES;
    assert(NSEqualRects(wide.frame, NSZeroRect));
    [sized columnAtIndex:0].hidden = NO;
    assert(fabs(wide.frame.size.width - 30) < 0.001);
    [sized rowAtIndex:0].hidden = YES;
    assert(NSEqualRects(wide.frame, NSZeroRect));
    [sized rowAtIndex:0].hidden = NO;
    assert(fabs(wide.frame.size.height - 20) < 0.001);

    NSView *mergedView = [[NSView alloc] initWithFrame:NSZeroRect];
    NSView *discardedA = [[NSView alloc] initWithFrame:NSZeroRect];
    NSView *discardedB = [[NSView alloc] initWithFrame:NSZeroRect];
    NSView *discardedC = [[NSView alloc] initWithFrame:NSZeroRect];
    NSGridView *merged = [NSGridView gridViewWithViews:@[
        @[mergedView, discardedA], @[discardedB, discardedC]
    ]];
    [merged setFrameSize:NSMakeSize(40, 40)];
    for (long long index = 0; index < 2; index++) {
        [merged columnAtIndex:index].width = 10;
        [merged rowAtIndex:index].height = 10;
    }
    NSGridCell *head = [merged cellAtColumnIndex:0 rowIndex:0];
    NSGridCell *right = [merged cellAtColumnIndex:1 rowIndex:0];
    NSGridCell *below = [merged cellAtColumnIndex:0 rowIndex:1];
    NSGridCell *tail = [merged cellAtColumnIndex:1 rowIndex:1];
    [head set_headOfMergedCell:head];
    [right set_headOfMergedCell:head];
    [below set_headOfMergedCell:head];
    [tail set_headOfMergedCell:head];
    assert(fabs(mergedView.frame.size.width - 20) < 0.001);
    assert(fabs(mergedView.frame.size.height - 20) < 0.001);
    assert([head _findMergeTail] == tail);
    assert(NSEqualRects([head _findMergeBounds], NSMakeRect(0, 0, 2, 2)));
    assert(discardedA.superview == nil && discardedB.superview == nil &&
           discardedC.superview == nil);
    NSView *mergedByAPI = [[NSView alloc] initWithFrame:NSZeroRect];
    NSView *removedByAPI = [[NSView alloc] initWithFrame:NSZeroRect];
    NSGridView *apiGrid = [NSGridView gridViewWithViews:@[
        @[mergedByAPI, removedByAPI], @[
            [[NSView alloc] initWithFrame:NSZeroRect],
            [[NSView alloc] initWithFrame:NSZeroRect]
        ]
    ]];
    [apiGrid setFrameSize:NSMakeSize(40, 40)];
    for (long long index = 0; index < 2; index++) {
        [apiGrid columnAtIndex:index].width = 10;
        [apiGrid rowAtIndex:index].height = 10;
    }
    [apiGrid mergeCellsInHorizontalRange:NSMakeRange(0, 2)
                            verticalRange:NSMakeRange(0, 2)];
    assert(fabs(mergedByAPI.frame.size.width - 20) < 0.001);
    assert(fabs(mergedByAPI.frame.size.height - 20) < 0.001);
    assert(removedByAPI.superview == nil);
    assert([[apiGrid cellAtColumnIndex:1 rowIndex:1] _isMerged]);
    NSRect mergeProbe = NSMakeRect(1, 1, 1, 1);
    assert([apiGrid _expandMergeBounds:&mergeProbe
                       ifNeededForCell:[apiGrid cellAtColumnIndex:1 rowIndex:1]]);
    assert(NSEqualRects(mergeProbe, NSMakeRect(0, 0, 2, 2)));
    mergeProbe = NSMakeRect(1, 0, 1, 1);
    assert([apiGrid _expandMergeBounds:&mergeProbe ifNeededForRow:[apiGrid rowAtIndex:0]]);
    assert(NSEqualRects(mergeProbe, NSMakeRect(0, 0, 2, 2)));
    mergeProbe = NSMakeRect(0, 1, 1, 1);
    assert([apiGrid _expandMergeBounds:&mergeProbe ifNeededForColumnAtIndex:0]);
    assert(NSEqualRects(mergeProbe, NSMakeRect(0, 0, 2, 2)));
    mergeProbe = NSMakeRect(0, 0, 2, 2);
    assert(![apiGrid _expandMergeBounds:&mergeProbe ifNeededForCell:head]);
    NSRect preservedFrame = mergedByAPI.frame;
    [apiGrid mergeCellsInHorizontalRange:NSMakeRange(2, 1)
                            verticalRange:NSMakeRange(0, 1)];
    assert(NSEqualRects(mergedByAPI.frame, preservedFrame));
    [merged removeRowAtIndex:0];
    assert([below _findMergeBounds].size.width == 1 &&
           [below _findMergeBounds].size.height == 1);

    NSView *survivingMergedView = [[NSView alloc] initWithFrame:NSZeroRect];
    NSGridView *removeMerged = [NSGridView gridViewWithViews:@[
        @[survivingMergedView, [[NSView alloc] initWithFrame:NSZeroRect]],
        @[[[NSView alloc] initWithFrame:NSZeroRect],
          [[NSView alloc] initWithFrame:NSZeroRect]]
    ]];
    [removeMerged mergeCellsInHorizontalRange:NSMakeRange(0, 2)
                                verticalRange:NSMakeRange(0, 2)];
    [removeMerged removeColumnAtIndex:1];
    assert(removeMerged.numberOfColumns == 1);
    assert(![[removeMerged cellAtColumnIndex:0 rowIndex:0] _isMerged]);
    assert([removeMerged cellAtColumnIndex:0 rowIndex:1].contentView != nil);
    return 0;
}
