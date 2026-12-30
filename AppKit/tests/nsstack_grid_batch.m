// SPDX-License-Identifier: MIT
// Batch regressions for stack visibility/gravity and grid spans/track edits.
#import <AppKit/NSStackView.h>
#import <AppKit/NSGridView.h>
#include <assert.h>
#include <math.h>

int main(void)
{
    NSStackView *stack = [[NSStackView alloc]
        initWithFrame:NSMakeRect(0, 0, 240, 40)];
    NSView *first = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 60, 20)];
    NSView *middle = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 40, 20)];
    NSView *last = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 60, 20)];
    [stack addView:first inGravity:NSStackViewGravityLeading];
    [stack addView:middle inGravity:NSStackViewGravityCenter];
    [stack addView:last inGravity:NSStackViewGravityTrailing];
    assert(fabs(middle.frame.origin.x - 100.0) < 0.01);
    [stack setVisibilityPriority:750 forView:first];
    assert(fabs([stack visibilityPriorityForView:first] - 750.0f) < 0.01);
    stack.detachesHiddenViews = YES;
    first.hidden = YES;
    assert(first.superview == nil && stack.detachedViews.count == 1);
    first.hidden = NO;
    assert(first.superview == stack && stack.detachedViews.count == 0);

    NSView *span = [[NSView alloc] initWithFrame:NSZeroRect];
    NSGridView *grid = [NSGridView gridViewWithViews:@[
        @[span, [[NSView alloc] initWithFrame:NSZeroRect]],
        @[[[NSView alloc] initWithFrame:NSZeroRect],
          [[NSView alloc] initWithFrame:NSZeroRect]]
    ]];
    [grid setFrameSize:NSMakeSize(100, 80)];
    for (long long index = 0; index < 2; index++) {
        [grid columnAtIndex:index].width = 20;
        [grid rowAtIndex:index].height = 10;
    }
    [grid mergeCellsInHorizontalRange:NSMakeRange(0, 2)
                         verticalRange:NSMakeRange(0, 2)];
    assert(fabs(span.frame.size.width - 45.0) < 0.01);
    assert(fabs(span.frame.size.height - 23.0) < 0.01);
    [grid insertColumnAtIndex:1 withViews:@[]];
    assert(grid.numberOfColumns == 3);
    [grid moveRowAtIndex:0 toIndex:1];
    assert(grid.numberOfRows == 2);
    return 0;
}
