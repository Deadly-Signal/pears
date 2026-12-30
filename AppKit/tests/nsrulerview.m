// SPDX-License-Identifier: MIT
// Model-state fixture for NSRulerView.
#import <AppKit/NSRulerView.h>
#import <AppKit/NSScrollView.h>

int main(void)
{
    NSScrollView *scrollView = [[NSScrollView alloc] init];
    NSRulerView *ruler = [[NSRulerView alloc]
        initWithScrollView:scrollView orientation:1];
    NSView *client = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 100, 80)];
    NSView *accessory = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 10, 10)];
    NSArray *markers = @[];

    if (ruler == nil || ruler.scrollView != scrollView || ruler.orientation != 1)
        return 1;
    ruler.clientView = client;
    ruler.measurementUnits = @"Centimeters";
    ruler.markers = markers;
    ruler.accessoryView = accessory;
    ruler.ruleThickness = 18.0;
    ruler.reservedThicknessForMarkers = 12.0;
    ruler.reservedThicknessForAccessoryView = 8.0;
    ruler.originOffset = 3.5;
    if (ruler.clientView != client || ruler.accessoryView != accessory ||
        ![ruler.measurementUnits isEqual:@"Centimeters"] ||
        ruler.markers.count != 0 || ruler.originOffset != 3.5 ||
        ruler.requiredThickness != 38.0)
        return 2;
    ruler.orientation = 0;
    return ruler.orientation == 0 ? 0 : 3;
}
