// SPDX-License-Identifier: MIT
#import <AppKit/NSLevelIndicatorCell.h>
#include <assert.h>

int main(void)
{
    NSLevelIndicatorCell *cell = [[NSLevelIndicatorCell alloc] init];
    assert(cell != nil);
    assert(cell.minValue == 0.0 && cell.maxValue == 5.0);
    cell.doubleValue = 7.0;
    assert(cell.doubleValue == 5.0);
    cell.minValue = -2.0;
    cell.maxValue = 8.0;
    cell.doubleValue = 3.0;
    assert(cell.doubleValue == 3.0);
    cell.numberOfTickMarks = 5;
    assert(cell.numberOfTickMarks == 5);
    assert([cell tickMarkValueAtIndex:2] == 3.0);
    assert(NSWidth([cell rectOfTickMarkAtIndex:2]) > 0.0);
    return 0;
}
