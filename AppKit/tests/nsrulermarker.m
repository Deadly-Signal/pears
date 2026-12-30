// SPDX-License-Identifier: MIT
// Cross-link NSRulerMarker state, copy, and image geometry.
#import <AppKit/NSImage.h>
#import <AppKit/NSRulerMarker.h>
#import <AppKit/NSRulerView.h>

@interface MarkerFixtureValue : NSObject <NSCopying>
@end

@implementation MarkerFixtureValue
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return self;
}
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

    NSRect horizontalRect = marker.imageRectInRuler;
    if (horizontalRect.origin.x != 0.0 || horizontalRect.origin.y != 0.0 ||
        horizontalRect.size.width != 18.0 || horizontalRect.size.height != 20.0 ||
        marker.thicknessRequiredInRuler != 2.0)
        return 2;

    NSRulerMarker *verticalMarker = [[NSRulerMarker alloc]
        initWithRulerView:vertical markerLocation:42.5 image:image
        imageOrigin:origin];
    NSRect verticalRect = verticalMarker.imageRectInRuler;
    if (verticalRect.origin.y != 16.0 ||
        verticalMarker.thicknessRequiredInRuler != 16.0)
        return 3;
    verticalMarker.markerLocation = 50.0;
    verticalMarker.removable = YES;
    MarkerFixtureValue *represented = [[MarkerFixtureValue alloc] init];
    verticalMarker.representedObject = represented;

    NSRulerMarker *copy = [verticalMarker copy];
    if (copy == nil || copy == marker || copy.ruler != vertical ||
        copy.markerLocation != 50.0 || !copy.isMovable || !copy.isRemovable ||
        copy.image != image || copy.representedObject != represented)
        return 4;

    return 0;
}
