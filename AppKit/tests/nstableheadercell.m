// SPDX-License-Identifier: MIT
// Verifies the stateful sorting model without claiming Tahoe rendering parity.
#import <AppKit/NSTableHeaderCell.h>

int main(void)
{
    NSTableHeaderCell *cell = [[NSTableHeaderCell alloc] initTextCell:@"Name"];
    struct CGRect bounds = {{0.0, 0.0}, {100.0, 20.0}};
    double unreservedWidth = [cell drawingRectForBounds:bounds].size.width;
    [cell _setSortable:1 showSortIndicator:1 ascending:1 priority:0
      highlightForSort:1];
    struct CGRect indicator = [cell sortIndicatorRectForBounds:bounds];
    BOOL ok = [cell _shouldLeaveSpaceForSortIndicator] &&
              [cell _shouldShowHighlightForSort] &&
              indicator.size.width > 0.0 && indicator.origin.x >= 0.0 &&
              [cell drawingRectForBounds:bounds].size.width < unreservedWidth;
    [cell _setSortable:0];
    ok = ok && ![cell _shouldLeaveSpaceForSortIndicator] &&
         [cell sortIndicatorRectForBounds:bounds].size.width == indicator.size.width &&
         [cell drawingRectForBounds:bounds].size.width == unreservedWidth;
    return ok ? 0 : 1;
}
