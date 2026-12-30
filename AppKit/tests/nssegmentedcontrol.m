// SPDX-License-Identifier: MIT
// Cross-link segment state; drawing and pointer tracking remain unverified.
#import <AppKit/NSSegmentedControl.h>

int main(void)
{
    NSSegmentedControl *control =
        [NSSegmentedControl segmentedControlWithLabels:@[@"List", @"Icons"]
                                          trackingMode:1
                                                target:nil
                                                action:NULL];
    control.segmentStyle = 2;
    control.segmentDistribution = 1;
    control.springLoaded = YES;
    control.selectedSegment = 1;
    if (![control isSelectedForSegment:1] ||
        [control isSelectedForSegment:0])
        return 4;
    [control setTag:42 forSegment:1];
    [control setWidth:120.0 forSegment:1];
    [control setToolTip:@"Icon view" forSegment:1];
    if (control.segmentCount != 2 || control.selectedSegment != 1 ||
        control.indexOfSelectedItem != 1 || control.selectedTag != 42 ||
        ![[control labelForSegment:1] isEqualToString:@"Icons"] ||
        [control widthForSegment:1] != 120.0 ||
        ![[control toolTipForSegment:1] isEqualToString:@"Icon view"] ||
        control.trackingMode != 1 || control.segmentStyle != 2 ||
        !control.isSpringLoaded)
        return 1;
    control.selectedSegment = -1;
    if (control.selectedTag != 0)
        return 5;
    control.selectedSegment = 0;
    if (![control selectSegmentWithTag:42] || control.selectedSegment != 1)
        return 6;
    [control setEnabled:NO forSegment:1];
    if (![control selectSegmentWithTag:42] || control.selectedSegment != 1)
        return 2;
    [control setSelected:YES forSegment:0];
    if (control.selectedSegment != 0 ||
        [control isSelectedForSegment:1] ||
        ![control isSelectedForSegment:0])
        return 7;
    [control setSelected:NO forSegment:2];
    [control setSelected:YES forSegment:-1];
    if (control.selectedSegment != 0 ||
        ![control isSelectedForSegment:0])
        return 8;
    return [control isEnabledForSegment:0] ? 0 : 3;
}
