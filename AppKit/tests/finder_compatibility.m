// SPDX-License-Identifier: MIT
// Finder-facing coverage for AppKit's affine-transform additions and the
// UIFoundation-reexported NSShadow surface.
#import <AppKit/NSAffineTransform.h>
#import <AppKit/NSShadow.h>
#import <AppKit/NSColor.h>

int main(void)
{
    NSAffineTransform *transform = [NSAffineTransform transform];
    if (!transform.isIdentity)
        return 1;
    [transform translateXBy:4.0 yBy:7.0];
    [transform scaleXBy:2.0 yBy:3.0];
    NSPoint point = [transform transformPoint:NSMakePoint(1.0, 1.0)];
    if (point.x != 6.0 || point.y != 10.0)
        return 1;
    if (transform.isIdentity || !transform.isRectilinear || transform.isSingular)
        return 3;
    NSRect mapped = [transform transformRect:NSMakeRect(0.0, 0.0, 2.0, 3.0)];
    if (mapped.origin.x != 4.0 || mapped.origin.y != 7.0 ||
        mapped.size.width != 4.0 || mapped.size.height != 9.0)
        return 4;

    NSShadow *shadow = [[NSShadow alloc] init];
    shadow.shadowColor = [NSColor blackColor];
    shadow.shadowOffset = NSMakeSize(2.0, -3.0);
    shadow.shadowBlurRadius = 4.0;
    if (shadow.shadowOffset.width != 2.0 ||
        shadow.shadowOffset.height != -3.0 ||
        shadow.shadowBlurRadius != 4.0)
        return 2;

    return 0;
}
