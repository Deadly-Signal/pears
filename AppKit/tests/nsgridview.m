// SPDX-License-Identifier: MIT
#import <AppKit/NSGridView.h>
#import <assert.h>

int main(void)
{
    NSGridView *grid = [NSGridView gridViewWithNumberOfColumns:2 rows:2];
    assert(grid.numberOfRows == 2 && grid.numberOfColumns == 2);
    NSView *view = [[NSView alloc] initWithFrame:NSZeroRect];
    NSGridRow *row = [grid insertRowAtIndex:1 withViews:@[view]];
    assert(row != nil && grid.numberOfRows == 3);
    assert([grid cellAtColumnIndex:0 rowIndex:1].contentView == view);
    assert([grid cellForView:view] == [grid cellAtColumnIndex:0 rowIndex:1]);
    [grid removeRowAtIndex:1];
    assert(grid.numberOfRows == 2 && [grid cellForView:view] == nil);
    return 0;
}
