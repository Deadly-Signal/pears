// SPDX-License-Identifier: MIT
// Cross-link segment state; drawing and pointer tracking remain unverified.
#import <AppKit/NSSegmentedControl.h>
#include <math.h>

int main(void)
{
    NSSegmentedControl *control =
        [NSSegmentedControl segmentedControlWithLabels:@[@"List", @"Icons"]
                                          trackingMode:1
                                                target:nil
                                                action:NULL];
    control.segmentStyle = 2;
    control.segmentDistribution = 1;
    if (control.hidesUnselectedLabelsWhenNecessary)
        return 14;
    control.hidesUnselectedLabelsWhenNecessary = YES;
    if (!control.hidesUnselectedLabelsWhenNecessary)
        return 15;
    control.hidesUnselectedLabelsWhenNecessary = NO;
    if (control.hidesUnselectedLabelsWhenNecessary)
        return 16;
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
    control.selectedSegment = 0;
    if (![control selectSegmentWithTag:42] || control.selectedSegment != 1)
        return 6;
    [control setEnabled:NO forSegment:1];
    if (control.selectedSegment != -1)
        return 17;
    control.selectedSegment = 1;
    if (control.selectedSegment != -1)
        return 18;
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
    if (![control isEnabledForSegment:0])
        return 3;
    [control setAlignment:3 forSegment:0];
    [control setImageScaling:2 forSegment:0];
    [control setShowsMenuIndicator:YES forSegment:0];
    NSMutableString *accessibilityLabel =
        [NSMutableString stringWithString:@"List segment"];
    NSMutableArray *inputLabels =
        [NSMutableArray arrayWithObject:@"Browse lists"];
    [control setAccessibilityIdentifier:@"list-segment" forSegment:0];
    [control setAccessibilityLabel:accessibilityLabel forSegment:0];
    [control setAccessibilityUserInputLabels:inputLabels forSegment:0];
    [accessibilityLabel appendString:@" changed"];
    [inputLabels addObject:@"changed"];
    if ([control alignmentForSegment:0] != 3 ||
        [control imageScalingForSegment:0] != 2 ||
        ![control showsMenuIndicatorForSegment:0] ||
        [control alignmentForSegment:-1] != 0 ||
        [control imageScalingForSegment:2] != 0 ||
        [control showsMenuIndicatorForSegment:2])
        return 13;

    // Resizing removes truncated segment state, clears a truncated selection,
    // and creates clean defaults when the control grows again.
    [control setLabel:@"Discarded" forSegment:1];
    control.selectedSegment = 1;
    control.segmentCount = 1;
    if (control.segmentCount != 1 || control.selectedSegment != -1)
        return 9;
    control.segmentCount = 2;
    if (control.segmentCount != 2 ||
        ![[control labelForSegment:1] isEqualToString:@""])
        return 10;

    // Invalid segment indices cannot mutate the valid segment collection.
    [control setLabel:@"Ignored" forSegment:-1];
    [control setTag:99 forSegment:2];
    [control setWidth:42.0 forSegment:-1];
    if (control.segmentCount != 2 ||
        ![[control labelForSegment:0] isEqualToString:@"List"] ||
        [control tagForSegment:0] != 0 || [control widthForSegment:0] != 0.0)
        return 11;

    // Textual segment properties are snapshots, and zero restores automatic
    // width. Invalid floating-point widths must not replace the last value.
    NSMutableString *mutableLabel = [NSMutableString stringWithString:@"Text"];
    NSMutableString *mutableTip = [NSMutableString stringWithString:@"Hint"];
    [control setLabel:mutableLabel forSegment:0];
    [control setToolTip:mutableTip forSegment:0];
    [mutableLabel appendString:@" changed"];
    [mutableTip appendString:@" changed"];
    [control setWidth:32.0 forSegment:0];
    [control setWidth:-1.0 forSegment:0];
    [control setWidth:INFINITY forSegment:0];
    [control setWidth:0.0 forSegment:0];
    [control setWidth:NAN forSegment:0];
    if (![[control labelForSegment:0] isEqualToString:@"Text"] ||
        ![[control toolTipForSegment:0] isEqualToString:@"Hint"] ||
        [control widthForSegment:0] != 0.0)
        return 12;

    // Structural edits preserve segment data and remap the selected index.
    control.segmentCount = 3;
    [control setLabel:@"Tail" forSegment:2];
    control.selectedSegment = 2;
    [control insertSegmentWithLabel:@"Inserted" atIndex:1 animated:NO];
    if (control.segmentCount != 4 || control.selectedSegment != 3 ||
        ![[control labelForSegment:1] isEqualToString:@"Inserted"] ||
        ![[control labelForSegment:3] isEqualToString:@"Tail"] ||
        ![control isSelectedForSegment:3])
        return 19;
    [control removeSegmentAtIndex:0 animated:NO];
    if (control.segmentCount != 3 || control.selectedSegment != 2 ||
        ![[control labelForSegment:2] isEqualToString:@"Tail"])
        return 20;
    [control removeSegmentAtIndex:2 animated:NO];
    if (control.selectedSegment != -1 || control.segmentCount != 2)
        return 21;
    [control insertSegmentWithLabel:@"Ignored" atIndex:4 animated:NO];
    [control removeSegmentAtIndex:-1 animated:NO];
    if (control.segmentCount != 2)
        return 22;
    return 0;
}
