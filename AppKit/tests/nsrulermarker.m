// SPDX-License-Identifier: MIT
// Cross-link NSRulerMarker state, copy, and image geometry.
#import <AppKit/NSImage.h>
#import <AppKit/NSRulerMarker.h>
#import <AppKit/NSRulerView.h>
#import <AppKit/NSEvent.h>
#include <math.h>

@interface MarkerFixtureValue : NSObject <NSCopying>
@end

@implementation MarkerFixtureValue
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return self;
}
@end

@interface MarkerMouseEvent : NSEvent {
    NSEventType _fixtureType;
    NSPoint _fixtureLocation;
}
- (instancetype)initWithType:(NSEventType)type location:(NSPoint)location;
@end

@implementation MarkerMouseEvent
- (instancetype)initWithType:(NSEventType)type location:(NSPoint)location
{
    self = [super init];
    if (self != nil) {
        _fixtureType = type;
        _fixtureLocation = location;
    }
    return self;
}
- (NSEventType)type { return _fixtureType; }
- (NSPoint)locationInWindow { return _fixtureLocation; }
@end

int main(void)
{
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(18.0, 20.0)];
    NSRulerView *horizontal = [[NSRulerView alloc]
        initWithScrollView:nil orientation:0];
    NSRulerView *vertical = [[NSRulerView alloc]
        initWithScrollView:nil orientation:1];
    NSPoint origin = NSMakePoint(2.0, 4.0);
    NSRulerMarker *marker = [[NSRulerMarker alloc]
        initWithRulerView:horizontal markerLocation:42.5 image:image
        imageOrigin:origin];
    if (marker == nil || marker.ruler != horizontal || !marker.isMovable ||
        marker.isRemovable || marker.isDragging || marker.markerLocation != 42.5 ||
        !NSEqualPoints(marker.imageOrigin, origin))
        return 1;
    marker.markerLocation = NAN;
    if (!isnan(marker.markerLocation))
        return 12;
    marker.markerLocation = INFINITY;
    if (!isinf(marker.markerLocation) || marker.markerLocation < 0.0)
        return 13;
    marker.markerLocation = -INFINITY;
    if (!isinf(marker.markerLocation) || marker.markerLocation > 0.0)
        return 14;
    marker.markerLocation = 42.5;
    marker.movable = -1;
    marker.removable = 2;
    marker.pinned = -3;
    if (marker.movable != 1 || marker.removable != 1 || marker.pinned != 1)
        return 10;
    marker.movable = 0;
    marker.removable = 0;
    marker.pinned = 0;
    if (marker.isMovable || marker.isRemovable || marker.isPinned)
        return 11;

    NSRect horizontalRect = marker.imageRectInRuler;
    if (horizontalRect.origin.x != 2.0 || horizontalRect.origin.y != -16.0 ||
        horizontalRect.size.width != 18.0 || horizontalRect.size.height != 20.0 ||
        marker.thicknessRequiredInRuler != 2.0)
        return 2;

    NSRulerMarker *verticalMarker = [[NSRulerMarker alloc]
        initWithRulerView:vertical markerLocation:42.5 image:image
        imageOrigin:origin];
    NSRect verticalRect = verticalMarker.imageRectInRuler;
    if (verticalRect.origin.x != 2.0 || verticalRect.origin.y != -16.0 ||
        verticalMarker.thicknessRequiredInRuler != 16.0)
        return 3;
    verticalMarker.markerLocation = 50.0;
    verticalMarker.removable = YES;
    verticalMarker.pinned = YES;
    MarkerFixtureValue *represented = [[MarkerFixtureValue alloc] init];
    verticalMarker.representedObject = represented;

    NSRulerMarker *copy = [verticalMarker copy];
    if (copy == nil || copy == marker || copy.ruler != vertical ||
        copy.markerLocation != 50.0 || !copy.isMovable || !copy.isRemovable ||
        !copy.isPinned ||
        copy.image != image || copy.representedObject != represented)
        return 4;

    NSEvent *begin = [[MarkerMouseEvent alloc]
        initWithType:NSEventTypeLeftMouseDown location:NSMakePoint(13.0, 5.0)];
    NSEvent *drag = [[MarkerMouseEvent alloc]
        initWithType:NSEventTypeLeftMouseDragged location:NSMakePoint(31.0, 5.0)];
    NSEvent *end = [[MarkerMouseEvent alloc]
        initWithType:NSEventTypeLeftMouseUp location:NSMakePoint(31.0, 5.0)];
    NSRulerMarker *dragged = [[NSRulerMarker alloc]
        initWithRulerView:horizontal markerLocation:0.0 image:image
        imageOrigin:origin];
    if (![dragged trackMouse:begin adding:YES] || !dragged.isDragging ||
        ![dragged trackMouse:drag adding:NO] || dragged.markerLocation != 18.0 ||
        ![dragged trackMouse:end adding:NO] || dragged.isDragging)
        return 5;

    dragged.pinned = YES;
    if ([dragged trackMouse:begin adding:YES] || dragged.isDragging)
        return 6;
    dragged.pinned = NO;
    dragged.movable = NO;
    if ([dragged trackMouse:begin adding:YES] || dragged.isDragging)
        return 7;

    dragged.movable = YES;
    if (![dragged trackMouse:begin adding:YES])
        return 8;
    dragged.pinned = YES;
    if (![dragged trackMouse:drag adding:NO] || dragged.markerLocation != 18.0 ||
        ![dragged trackMouse:end adding:NO] || dragged.isDragging)
        return 9;

    return 0;
}
