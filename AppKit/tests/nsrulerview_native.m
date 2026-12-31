// SPDX-License-Identifier: MIT
// Native ruler behavior checks: scaling, marker placement, and invalidation.
#import <AppKit/NSRulerView.h>
#import <AppKit/NSRulerMarker.h>
#import <AppKit/NSView.h>
#import <Foundation/NSArray.h>
#import <math.h>

@interface NSRulerView (PearsNativeRulerFixture)
- (NSRulerMarker *)_markerHitTest:(NSPoint)point;
- (void)drawMarkersInRect:(NSRect)rect;
@end

int main(void)
{
    NSRulerView *ruler = [[NSRulerView alloc]
        initWithScrollView:nil orientation:0];
    NSView *client = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 200, 100)];
    client.bounds = NSMakeRect(10, 20, 100, 50);
    ruler.frame = NSMakeRect(0, 0, 240, 24);
    ruler.clientView = client;
    ruler.originOffset = 4.0;

    if (fabs([ruler _locationFromUnitsValue:10.0] - 24.0) > 0.001 ||
        fabs([ruler _unitsForRulerLocation:24.0] - 10.0) > 0.001)
        return 1;

    NSRulerMarker *marker = [[NSRulerMarker alloc]
        initWithRulerView:ruler markerLocation:44.0 image:nil
        imageOrigin:NSMakePoint(0.0, 0.0)];
    [ruler addMarker:marker];
    if (ruler.markers.count != 1 ||
        [ruler _markerHitTest:NSMakePoint(44.0, 8.0)] != marker)
        return 2;

    marker.markerLocation = 71.0;
    if (marker.markerLocation != 71.0 ||
        [ruler _markerHitTest:NSMakePoint(71.0, 8.0)] != marker)
        return 3;
    [ruler drawMarkersInRect:ruler.bounds];
    marker.markerLocation = NAN;
    if (marker.markerLocation != 71.0)
        return 5;
    marker.markerLocation = 71.0;
    [ruler removeMarker:marker];
    if (ruler.markers.count != 0 ||
        [ruler _markerHitTest:NSMakePoint(71.0, 8.0)] != nil)
        return 4;
    return 0;
}
