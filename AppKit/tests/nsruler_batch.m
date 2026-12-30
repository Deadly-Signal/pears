// SPDX-License-Identifier: MIT
// Batch regression checks for routed ruler-marker interaction and geometry.
#import <AppKit/NSRulerView.h>
#import <AppKit/NSRulerMarker.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSImage.h>
#include <math.h>

@interface RulerBatchEvent : NSEvent {
    NSEventType _kind;
    NSPoint _point;
}
- (instancetype)initWithType:(NSEventType)type point:(NSPoint)point;
@end

@implementation RulerBatchEvent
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

@interface NSRulerView (RulerBatchPrivate)
- (signed char)trackMarker:(NSRulerMarker *)marker withMouseEvent:(NSEvent *)event;
- (NSRulerMarker *)_markerHitTest:(NSPoint)point;
- (void)_addMarker:(NSRulerMarker *)marker;
- (void)_cancelAddMarker:(NSRulerMarker *)marker;
- (void)rightMouseDown:(NSEvent *)event;
@end

int main(void)
{
    NSRulerView *ruler = [[NSRulerView alloc]
        initWithScrollView:nil orientation:0];
    ruler.frame = NSMakeRect(0.0, 0.0, 200.0, 24.0);
    NSRulerMarker *marker = [[NSRulerMarker alloc]
        initWithRulerView:ruler markerLocation:30.0 image:nil
        imageOrigin:NSZeroPoint];
    [ruler _addMarker:marker];
    if (ruler.markers.count != 1 ||
        [ruler _markerHitTest:NSMakePoint(30.0, 10.0)] != marker)
        return 1;

    NSEvent *down = [[RulerBatchEvent alloc]
        initWithType:NSEventTypeLeftMouseDown point:NSMakePoint(30.0, 10.0)];
    NSEvent *drag = [[RulerBatchEvent alloc]
        initWithType:NSEventTypeLeftMouseDragged point:NSMakePoint(56.0, 10.0)];
    NSEvent *up = [[RulerBatchEvent alloc]
        initWithType:NSEventTypeLeftMouseUp point:NSMakePoint(56.0, 10.0)];
    if (![ruler trackMarker:marker withMouseEvent:down] ||
        !marker.isDragging ||
        ![ruler trackMarker:marker withMouseEvent:drag] ||
        fabs(marker.markerLocation - 56.0) > 0.001 ||
        ![ruler trackMarker:marker withMouseEvent:up] || marker.isDragging)
        return 2;

    marker.removable = YES;
    NSEvent *rightDown = [[RulerBatchEvent alloc]
        initWithType:NSEventTypeRightMouseDown point:NSMakePoint(56.0, 10.0)];
    [ruler rightMouseDown:rightDown];
    if (ruler.markers.count != 0)
        return 3;
    [ruler _addMarker:marker];
    [ruler _cancelAddMarker:marker];
    if (ruler.markers.count != 0)
        return 4;
    return 0;
}
