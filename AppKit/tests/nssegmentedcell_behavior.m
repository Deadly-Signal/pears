// SPDX-License-Identifier: MIT
// Focused cell-model check for segment state and bounds-safe layout.
#import <AppKit/NSSegmentedCell.h>

int main(void)
{
    NSSegmentedCell *cell = [[NSSegmentedCell alloc] init];
    cell.segmentCount = 3;
    [cell setLabel:@"First" forSegment:0];
    [cell setLabel:@"Second" forSegment:1];
    [cell setWidth:40.0 forSegment:0];
    cell.selectedSegment = 1;
    if (cell.segmentCount != 3 || cell.selectedSegment != 1 ||
        ![[cell labelForSegment:1] isEqualToString:@"Second"] ||
        [cell widthForSegment:0] != 40.0 ||
        ![cell isSelectedForSegment:1] ||
        [cell rectForSegment:3 inFrame:NSMakeRect(0.0, 0.0, 100.0, 20.0)].size.width != 0.0)
        return 1;
    [cell setSegmentCount:1];
    if (cell.selectedSegment != -1 || [cell tagForSegment:-1] != 0)
        return 2;
    return 0;
}
