// SPDX-License-Identifier: MIT
#import <AppKit/NSGridView.h>
#import <assert.h>
#import <math.h>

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
    return 0;
}
