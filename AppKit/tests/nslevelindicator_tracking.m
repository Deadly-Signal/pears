// SPDX-License-Identifier: MIT
#import <AppKit/NSLevelIndicator.h>

#include <assert.h>

@interface NSLevelIndicator (TrackingTestEvent)
- (instancetype)initWithPoint:(NSPoint)point;
@end

@implementation NSLevelIndicator (TrackingTestEvent)
- (instancetype)initWithPoint:(NSPoint)point
{
    (void)point;
    return self;
}
@end

int main(void)
{
    NSLevelIndicator *indicator =
        [[NSLevelIndicator alloc] initWithFrame:NSMakeRect(10, 20, 100, 12)];
    indicator.minValue = -2.0;
    indicator.maxValue = 8.0;
    indicator.warningValue = 5.0;
    indicator.criticalValue = 7.0;
    indicator.numberOfTickMarks = 5;
    indicator.editable = 1;
    indicator.doubleValue = 0.0;
    assert(indicator.doubleValue == 0.0);
    indicator.doubleValue = 6.0;
    assert(indicator.doubleValue == 6.0);
    indicator.fillColor = nil;
    indicator.warningFillColor = nil;
    indicator.criticalFillColor = nil;
    assert(indicator.fillColor == nil);
    return 0;
}
