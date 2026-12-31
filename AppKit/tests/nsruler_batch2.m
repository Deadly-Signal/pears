// SPDX-License-Identifier: MIT
// Client negotiation, axis-scaled marker movement, and accessibility checks.
#import <AppKit/NSRulerView.h>
#import <AppKit/NSRulerMarker.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSView.h>
#include <math.h>

@interface RulerBatch2Event : NSEvent {
    NSEventType _kind;
    NSPoint _point;
}
- (instancetype)initWithType:(NSEventType)type point:(NSPoint)point;
@end

@implementation RulerBatch2Event
- (instancetype)initWithType:(NSEventType)type point:(NSPoint)point
{
    self = [super init];
    if (self != nil) {
        _kind = type;
        _point = point;
    }
    return self;
}
- (NSEventType)type { return _kind; }
- (NSPoint)locationInWindow { return _point; }
@end

@interface RulerBatch2Client : NSView
@property (nonatomic) NSUInteger addCalls;
@property (nonatomic) NSUInteger removeCalls;
@property (nonatomic) NSUInteger moveCalls;
@property (nonatomic) BOOL acceptsMarker;
@end

@implementation RulerBatch2Client
- (BOOL)rulerView:(NSRulerView *)ruler willAddMarker:(NSRulerMarker *)marker
           atPoint:(NSPoint)point
{
    (void)ruler;
    self.addCalls++;
    marker.markerLocation = point.x;
    return self.acceptsMarker;
}
- (void)rulerView:(NSRulerView *)ruler didRemoveMarker:(NSRulerMarker *)marker
{
    (void)ruler;
    (void)marker;
    self.removeCalls++;
}
- (void)rulerView:(NSRulerView *)ruler didMoveMarker:(NSRulerMarker *)marker
{
    (void)ruler;
    (void)marker;
    self.moveCalls++;
}
@end

@interface NSRulerView (RulerBatch2Private)
- (void)mouseDown:(NSEvent *)event;
- (void)rightMouseDown:(NSEvent *)event;
- (id)accessibilityRoleAttribute;
- (id)accessibilityChildrenAttribute;
- (id)accessibilityUnitsAttribute;
- (id)accessibilityPositionOfChild:(id)child;
@end

int main(void)
{
    NSRulerView *ruler = [[NSRulerView alloc] initWithScrollView:nil orientation:0];
    ruler.frame = NSMakeRect(0, 0, 200, 24);
    RulerBatch2Client *client = [[RulerBatch2Client alloc]
        initWithFrame:NSMakeRect(0, 0, 100, 40)];
    client.acceptsMarker = YES;
    ruler.clientView = client;
    NSEvent *down = [[RulerBatch2Event alloc]
        initWithType:NSEventTypeLeftMouseDown point:NSMakePoint(45, 10)];
    [ruler mouseDown:down];
    if (client.addCalls != 1 || ruler.markers.count != 1 ||
        fabs(((NSRulerMarker *)ruler.markers[0]).markerLocation - 45.0) > 0.001)
        return 1;
    NSRulerMarker *marker = ruler.markers[0];
    NSEvent *markerDown = [[RulerBatch2Event alloc]
        initWithType:NSEventTypeLeftMouseDown point:NSMakePoint(45, 10)];
    NSEvent *markerDrag = [[RulerBatch2Event alloc]
        initWithType:NSEventTypeLeftMouseDragged point:NSMakePoint(62, 10)];
    NSEvent *markerUp = [[RulerBatch2Event alloc]
        initWithType:NSEventTypeLeftMouseUp point:NSMakePoint(62, 10)];
    if (![ruler trackMarker:marker withMouseEvent:markerDown] ||
        ![ruler trackMarker:marker withMouseEvent:markerDrag] ||
        client.moveCalls != 1 ||
        fabs(marker.markerLocation - 62.0) > 0.001 ||
        ![ruler trackMarker:marker withMouseEvent:markerUp])
        return 5;
    marker.removable = YES;
    NSEvent *right = [[RulerBatch2Event alloc]
        initWithType:NSEventTypeRightMouseDown point:NSMakePoint(62, 10)];
    [ruler rightMouseDown:right];
    if (client.removeCalls != 1 || ruler.markers.count != 0)
        return 2;
    if (![[ruler accessibilityRoleAttribute] isEqual:@"AXRuler"] ||
        [ruler accessibilityChildrenAttribute] != ruler.markers)
        return 3;
    ruler.measurementUnits = @"Points";
    if (![[ruler accessibilityUnitsAttribute] isEqual:@"Points"])
        return 4;
    return 0;
}
