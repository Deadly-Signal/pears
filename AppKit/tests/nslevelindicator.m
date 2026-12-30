// SPDX-License-Identifier: MIT
#import <AppKit/NSLevelIndicator.h>

#include <assert.h>
#include <float.h>
#include <math.h>

int main(void)
{
    NSLevelIndicator *indicator =
        [[NSLevelIndicator alloc] initWithFrame:NSMakeRect(0, 0, 100, 12)];
    assert(indicator.minValue == 0.0);
    assert(indicator.maxValue == 1.0);
    indicator.minValue = -2.0;
    indicator.maxValue = 8.0;
    indicator.warningValue = 5.0;
    indicator.criticalValue = 7.0;
    assert(indicator.warningValue == 5.0);
    assert(indicator.criticalValue == 7.0);
    indicator.warningValue = NAN;
    indicator.criticalValue = INFINITY;
    assert(indicator.warningValue == 5.0);
    assert(indicator.criticalValue == 7.0);
    indicator.doubleValue = 9.0;
    assert(indicator.doubleValue == 8.0);
    indicator.doubleValue = -3.0;
    assert(indicator.doubleValue == -2.0);
    indicator.levelIndicatorStyle = NSDiscreteCapacityLevelIndicatorStyle;
    indicator.levelIndicatorStyle = (NSLevelIndicatorStyle)99;
    assert(indicator.levelIndicatorStyle == NSDiscreteCapacityLevelIndicatorStyle);
    indicator.levelIndicatorStyle = NSRatingLevelIndicatorStyle;
    assert(indicator.levelIndicatorStyle == NSRatingLevelIndicatorStyle);
    indicator.levelIndicatorStyle = NSDiscreteCapacityLevelIndicatorStyle;
    indicator.editable = 1;
    assert(indicator.levelIndicatorStyle == NSDiscreteCapacityLevelIndicatorStyle);
    assert(indicator.isEditable);
    indicator.numberOfTickMarks = 5;
    indicator.numberOfMajorTickMarks = 9;
    assert(indicator.numberOfTickMarks == 5);
    assert(indicator.numberOfMajorTickMarks == 5);
    assert([indicator tickMarkValueAtIndex:0] == -2.0);
    assert([indicator tickMarkValueAtIndex:2] == 3.0);
    assert([indicator tickMarkValueAtIndex:4] == 8.0);
    assert(isnan([indicator tickMarkValueAtIndex:-1]));
    assert(isnan([indicator tickMarkValueAtIndex:5]));
    indicator.numberOfTickMarks = -3;
    assert(indicator.numberOfTickMarks == 0);
    assert(indicator.numberOfMajorTickMarks == 0);
    indicator.tickMarkPosition = NSTickMarkPositionAbove;
    assert(indicator.tickMarkPosition == NSTickMarkPositionAbove);
    indicator.tickMarkPosition = (NSTickMarkPosition)2;
    assert(indicator.tickMarkPosition == NSTickMarkPositionAbove);
    indicator.minValue = -DBL_MAX;
    indicator.maxValue = DBL_MAX;
    indicator.numberOfTickMarks = 3;
    assert([indicator tickMarkValueAtIndex:0] == -DBL_MAX);
    assert([indicator tickMarkValueAtIndex:1] == 0.0);
    assert([indicator tickMarkValueAtIndex:2] == DBL_MAX);
    return 0;
}
