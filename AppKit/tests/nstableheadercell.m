// SPDX-License-Identifier: MIT
// Verifies the stateful sorting model without claiming Tahoe rendering parity.
#import <AppKit/NSTableHeaderCell.h>
#import <AppKit/NSImage.h>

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
              indicator.size.width == bounds.size.height &&
              indicator.origin.x == bounds.origin.x + bounds.size.width -
                                    bounds.size.height &&
              indicator.origin.y == bounds.origin.y &&
              [cell drawingRectForBounds:bounds].size.width < unreservedWidth;
    [cell _setSortable:0];
    ok = ok && ![cell _shouldLeaveSpaceForSortIndicator] &&
         [cell sortIndicatorRectForBounds:bounds].size.width == indicator.size.width &&
         [cell drawingRectForBounds:bounds].size.width == unreservedWidth;
    NSImage *sortImage = [[NSImage alloc] initWithSize:(NSSize){8.0, 8.0}];
    [cell _setIndicatorImage:sortImage];
    ok = ok && [cell _indicatorImage] == sortImage;
    [cell _setIndicatorImage:nil];
    ok = ok && [cell _indicatorImage] == nil;
    return ok ? 0 : 1;
}
