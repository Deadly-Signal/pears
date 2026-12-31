// SPDX-License-Identifier: MIT
// Numeric ruler feedback, axis conversion, marker accessibility, and negotiation.
#import <AppKit/NSRulerView.h>
#import <AppKit/NSRulerMarker.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSView.h>
#include <math.h>

@interface NSRulerView (PearsRulerAccessibilityFixture)
- (void)accessibilityPerformAction:(id)action;
@end

@interface RulerNumericEvent : NSEvent {
    NSEventType _numericType;
    NSPoint _point;
}
- (instancetype)initWithType:(NSEventType)type point:(NSPoint)point;
@end

@implementation RulerNumericEvent
- (instancetype)initWithType:(NSEventType)type point:(NSPoint)point
{
    self = [super init];
    if (self != nil) {
        _numericType = type;
        _point = point;
    }
    return self;
}
- (NSEventType)type { return _numericType; }
- (NSPoint)locationInWindow { return _point; }
@end

@interface RulerNumericClient : NSView
@property BOOL accepts;
@property NSUInteger addCount;
@end

@implementation RulerNumericClient
- (BOOL)rulerView:(NSRulerView *)ruler willAddMarker:(NSRulerMarker *)marker
           atPoint:(NSPoint)point
{
    (void)ruler;
    (void)marker;
    (void)point;
    self.addCount++;
    return self.accepts;
}
@end

int main(void)
{
    NSRulerView *ruler = [[NSRulerView alloc] initWithScrollView:nil orientation:0];
    ruler.frame = NSMakeRect(0, 0, 240, 24);
    RulerNumericClient *client = [[RulerNumericClient alloc]
        initWithFrame:NSMakeRect(0, 0, 120, 40)];
    ruler.clientView = client;
    client.accepts = NO;
    NSEvent *down = [[RulerNumericEvent alloc]
        initWithType:NSEventTypeLeftMouseDown point:NSMakePoint(42, 10)];
    [ruler mouseDown:down];
    if (client.addCount != 1 || ruler.markers.count != 0)
        return 1;

    NSRulerMarker *marker = [[NSRulerMarker alloc]
        initWithRulerView:ruler markerLocation:20 image:nil imageOrigin:NSZeroPoint];
    [ruler addMarker:marker];
    NSEvent *start = [[RulerNumericEvent alloc]
        initWithType:NSEventTypeLeftMouseDown point:NSMakePoint(20, 10)];
    NSEvent *move = [[RulerNumericEvent alloc]
        initWithType:NSEventTypeLeftMouseDragged point:NSMakePoint(35, 10)];
    NSEvent *end = [[RulerNumericEvent alloc]
        initWithType:NSEventTypeLeftMouseUp point:NSMakePoint(35, 10)];
    if (![ruler trackMarker:marker withMouseEvent:start] ||
        ![ruler trackMarker:marker withMouseEvent:move] ||
        fabs(marker.markerLocation - 35.0) > 0.001 ||
        ![ruler trackMarker:marker withMouseEvent:end] || marker.isDragging)
        return 2;

    if (![[marker accessibilityRoleAttribute] isEqual:@"AXRulerMarker"] ||
        [marker accessibilityParentAttribute] != ruler ||
        fabs([[marker accessibilityValueAttribute] doubleValue] - 35.0) > 0.001)
        return 3;
    marker.removable = YES;
    [marker accessibilityPerformAction:@"AXRemove"];
    if (ruler.markers.count != 0)
        return 4;

    NSRulerMarker *accessibleMarker = [[NSRulerMarker alloc]
        initWithRulerView:ruler markerLocation:60 image:nil imageOrigin:NSZeroPoint];
    [ruler addMarker:accessibleMarker];
    [ruler accessibilityPerformAction:@"AXShowMenu"];
    if (ruler.markers.count != 1 || ruler.markers[0] != accessibleMarker)
        return 7;

    NSView *scaledClient = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 200, 30)];
    scaledClient.bounds = NSMakeRect(10, 0, 100, 30);
    ruler.clientView = scaledClient;
    if (fabs([ruler _locationFromUnitsValue:5.0] - 30.0) > 0.001 ||
        fabs([ruler _unitsForRulerLocation:30.0] - 5.0) > 0.001)
        return 5;
    ruler.orientation = 1;
    ruler.reservedThicknessForAccessoryView = 12.0;
    if (ruler.orientation != 1 || ruler.requiredThickness < 12.0)
        return 6;
    return 0;
}
