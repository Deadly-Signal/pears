// SPDX-License-Identifier: MIT
// Model-state fixture for NSRulerView.
#import <AppKit/NSRulerView.h>
#import <AppKit/NSRulerMarker.h>
#import <AppKit/NSScrollView.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSNumber.h>
#include <float.h>
#include <math.h>

@interface NSRulerView (PearsRulerDrawingFixture)
- (void)drawHashMarksAndLabelsInRect:(NSRect)rect;
@end

@interface FlippedRulerScrollView : NSScrollView
@end

@implementation FlippedRulerScrollView
- (BOOL)isFlipped { return YES; }
@end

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
    ruler.frame = NSMakeRect(5.0, 7.0, 100.0, 30.0);
    if (ruler.clientView != client || ruler.accessoryView != accessory ||
        ![ruler.measurementUnits isEqual:@"Centimeters"] ||
        ruler.markers.count != 0 || ruler.originOffset != 3.5 ||
        ruler.requiredThickness != 16.0 || accessory.superview != ruler)
        return 2;
    ruler.ruleThickness = NAN;
    ruler.reservedThicknessForMarkers = -1.0;
    if (ruler.ruleThickness != 18.0 ||
        ruler.reservedThicknessForMarkers != 12.0)
        return 24;
    if (ruler.baselineLocation != 5.0 || ruler.isFlipped)
        return 3;
    if (ruler.accessoryView.frame.size.width != 8.0)
        return 14;
    ruler.reservedThicknessForAccessoryView = 14.0;
    if (ruler.accessoryView.frame.size.width != 14.0 ||
        ruler.requiredThickness != 22.0)
        return 15;
    ruler.reservedThicknessForAccessoryView = -4.0;
    if (ruler.accessoryView.frame.size.width != 0.0 ||
        ruler.requiredThickness != 4.0)
        return 16;
    ruler.reservedThicknessForAccessoryView = 8.0;
    ruler.ruleThickness = 18.0;
    ruler.reservedThicknessForMarkers = 12.0;
    if (ruler.requiredThickness != 16.0)
        return 17;
    ruler.frame = NSMakeRect(5.0, 7.0, 100.0, 10.0);
    if (accessory.frame.size.width != 8.0 ||
        accessory.frame.size.height != 10.0)
        return 18;
    ruler.orientation = 0;
    if (accessory.frame.size.width != 100.0 ||
        accessory.frame.size.height != 8.0)
        return 19;
    ruler.orientation = 1;
    if (accessory.frame.size.width != 8.0 ||
        accessory.frame.size.height != 10.0)
        return 20;
    if ([ruler _locationFromUnitsValue:10.0] != 15.0 ||
        [ruler _unitsForRulerLocation:15.0] != 10.0)
        return 11;
    if ([ruler _locationFromUnitsValue:NAN] != 0.0 ||
        [ruler _locationFromUnitsValue:INFINITY] != 0.0 ||
        [ruler _unitsForRulerLocation:NAN] != 0.0 ||
        [ruler _unitsForRulerLocation:INFINITY] != 0.0)
        return 22;
    client.bounds = NSMakeRect(20.0, 30.0, 50.0, 40.0);
    client.frame = NSMakeRect(0.0, 0.0, 100.0, 80.0);
    if ([ruler _locationFromUnitsValue:5.0] != 55.0 ||
        [ruler _unitsForRulerLocation:55.0] != 5.0)
        return 12;
    ruler.orientation = 0;
    if ([ruler _locationFromUnitsValue:5.0] != 45.0 ||
        [ruler _unitsForRulerLocation:45.0] != 5.0)
        return 13;
    client.bounds = NSMakeRect(20.0, DBL_MAX, 50.0, 40.0);
    if ([ruler _locationFromUnitsValue:DBL_MAX] != 0.0)
        return 23;
    client.bounds = NSMakeRect(20.0, 30.0, 50.0, 40.0);
    ruler.orientation = 1;
    id firstMarker = [[NSRulerMarker alloc] initWithRulerView:ruler
        markerLocation:12.0 image:nil imageOrigin:NSZeroPoint];
    id secondMarker = [[NSRulerMarker alloc] initWithRulerView:ruler
        markerLocation:24.0 image:nil imageOrigin:NSZeroPoint];
    id invalidMarker = [[NSRulerMarker alloc] initWithRulerView:ruler
        markerLocation:NAN image:nil imageOrigin:NSZeroPoint];
    ruler.markers = @[firstMarker];
    [ruler addMarker:invalidMarker];
    [ruler addMarker:(NSRulerMarker *)[[NSObject alloc] init]];
    [ruler addMarker:secondMarker];
    [ruler addMarker:firstMarker];
    if (ruler.markers.count != 2 || ruler.markers[0] != firstMarker ||
        ruler.markers[1] != secondMarker)
        return 7;
    [ruler removeMarker:firstMarker];
    [ruler removeMarker:firstMarker];
    if (ruler.markers.count != 1 || ruler.markers[0] != secondMarker)
        return 8;
    ruler.orientation = 0;
    if (ruler.baselineLocation != 7.0 || !ruler.isFlipped)
        return 4;
    NSView *replacementAccessory = [[NSView alloc]
        initWithFrame:NSMakeRect(0, 0, 4, 4)];
    ruler.accessoryView = replacementAccessory;
    if (accessory.superview != nil || replacementAccessory.superview != ruler ||
        ruler.accessoryView != replacementAccessory)
        return 9;
    ruler.accessoryView = nil;
    if (replacementAccessory.superview != nil || ruler.accessoryView != nil)
        return 10;

    FlippedRulerScrollView *flippedScrollView =
        [[FlippedRulerScrollView alloc] init];
    NSRulerView *verticalRuler = [[NSRulerView alloc]
        initWithScrollView:flippedScrollView orientation:1];
    if (!verticalRuler.isFlipped)
        return 5;

    // Drawing without a current graphics context must be safe, and an unknown
    // unit name must not make the ruler attempt invalid spacing calculations.
    ruler.measurementUnits = @"Furlongs";
    [ruler drawHashMarksAndLabelsInRect:ruler.bounds];
    ruler.measurementUnits = @"Inches";
    [ruler drawHashMarksAndLabelsInRect:ruler.bounds];
    [NSRulerView registerUnitWithName:@"Parsecs" abbreviation:@"pc"
        unitToPointsConversionFactor:1000.0
        stepUpCycle:@[@1.0, @3.0, @9.0]
        stepDownCycle:@[@1.0, @3.0, @9.0]];
    ruler.measurementUnits = @"Parsecs";
    [ruler drawHashMarksAndLabelsInRect:ruler.bounds];
    if (![ruler.measurementUnits isEqual:@"Parsecs"])
        return 21;
    [NSRulerView registerUnitWithName:@"UnevenCycle" abbreviation:@"u"
        unitToPointsConversionFactor:1.0
        stepUpCycle:@[@1.0, @4.0] stepDownCycle:@[@1.0, @2.0, @3.0]];
    ruler.measurementUnits = @"UnevenCycle";
    [ruler drawHashMarksAndLabelsInRect:ruler.bounds];
    [NSRulerView registerUnitWithName:@"UnevenCycle" abbreviation:@"u2"
        unitToPointsConversionFactor:2.0
        stepUpCycle:@[@1.0, @4.0] stepDownCycle:@[@1.0, @2.0, @3.0]];
    [ruler drawHashMarksAndLabelsInRect:ruler.bounds];
    [NSRulerView registerUnitWithName:@"Invalid" abbreviation:@""
        unitToPointsConversionFactor:1000.0
        stepUpCycle:@[@1.0] stepDownCycle:@[@1.0]];
    ruler.measurementUnits = @"Invalid";
    [ruler drawHashMarksAndLabelsInRect:ruler.bounds];
    // Setters affecting the scale or coordinate origin invalidate ruler state;
    // assigning equal values remains safe and keeps model updates deterministic.
    ruler.clientView = client;
    ruler.measurementUnits = @"Points";
    ruler.originOffset = -12.0;
    ruler.ruleThickness = 20.0;
    if (ruler.originOffset != -12.0 || ruler.ruleThickness != 20.0 ||
        ![ruler.measurementUnits isEqual:@"Points"] || ruler.clientView != client)
        return 6;
    return 0;
}
