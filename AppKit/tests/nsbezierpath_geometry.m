// SPDX-License-Identifier: MIT
#import <AppKit/NSBezierPath.h>
#include <math.h>

int main(void)
{
    NSBezierPath *path = [NSBezierPath bezierPath];
    [path moveToPoint:NSMakePoint(1, 2)];
    [path curveToPoint:NSMakePoint(8, 2)
         controlPoint1:NSMakePoint(3, 7) controlPoint2:NSMakePoint(6, 7)];
    NSRect controlBounds = path.controlPointBounds;
    if (path.elementCount != 2 || path.currentPoint.x != 8 ||
        controlBounds.origin.y > 2 || controlBounds.size.height < 5)
        return 1;
    path.flatness = 0.25;
    path.miterLimit = 4.0;
    path.lineCapStyle = NSRoundLineCapStyle;
    path.lineJoinStyle = NSBevelLineJoinStyle;
    if (path.flatness != 0.25 || path.miterLimit != 4.0 ||
        path.lineCapStyle != NSRoundLineCapStyle ||
        path.lineJoinStyle != NSBevelLineJoinStyle)
        return 2;
    CGPathRef copiedPath = path.CGPath;
    NSBezierPath *bridge = [NSBezierPath bezierPathWithCGPath:copiedPath];
    CGPathRelease(copiedPath);
    if (bridge.elementCount != path.elementCount)
        return 3;
    [bridge removeAllPoints];
    if (!bridge.empty)
        return 4;
    return 0;
}
