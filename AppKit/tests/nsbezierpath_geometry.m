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
    NSPoint elementPoints[3] = { NSZeroPoint, NSZeroPoint, NSZeroPoint };
    if ([path elementAtIndex:1 associatedPoints:elementPoints] !=
            NSCurveToBezierPathElement ||
        elementPoints[2].x != 8 || elementPoints[2].y != 2 ||
        path.bounds.origin.x > 1 || path.bounds.size.width < 7)
        return 5;
    NSBezierPath *closedPath = [NSBezierPath bezierPath];
    [closedPath moveToPoint:NSMakePoint(0, 0)];
    [closedPath closePath];
    if ([closedPath elementAtIndex:1] != NSClosePathBezierPathElement)
        return 7;
    [path lineToPoint:NSMakePoint(INFINITY, 4)];
    if (path.elementCount != 2)
        return 6;
    path.flatness = 0.25;
    path.miterLimit = 4.0;
    path.lineCapStyle = NSRoundLineCapStyle;
    path.lineJoinStyle = NSBevelLineJoinStyle;
    if (path.flatness != 0.25 || path.miterLimit != 4.0 ||
        path.lineCapStyle != NSRoundLineCapStyle ||
        path.lineJoinStyle != NSBevelLineJoinStyle)
        return 2;
    path.windingRule = NSEvenOddWindingRule;
    NSBezierPath *styledCopy = [path copy];
    if (styledCopy.windingRule != NSEvenOddWindingRule ||
        styledCopy.lineCapStyle != NSRoundLineCapStyle ||
        styledCopy.lineJoinStyle != NSBevelLineJoinStyle)
        return 8;
    CGPathRef copiedPath = path.CGPath;
    NSBezierPath *bridge = [NSBezierPath bezierPathWithCGPath:copiedPath];
    CGPathRelease(copiedPath);
    if (bridge.elementCount != path.elementCount)
        return 3;
    NSBezierPath *arc = [NSBezierPath bezierPath];
    [arc appendBezierPathWithArcWithCenter:NSMakePoint(2, 3) radius:5
                                startAngle:0 endAngle:90 clockwise:NO];
    NSPoint arcEnd = arc.currentPoint;
    if (arc.empty || fabs(arcEnd.x - 2.0) > 1e-8 ||
        fabs(arcEnd.y - 8.0) > 1e-8)
        return 9;
    NSBezierPath *arcTo = [NSBezierPath bezierPath];
    [arcTo moveToPoint:NSMakePoint(0, 0)];
    [arcTo appendBezierPathWithArcFromPoint:NSMakePoint(10, 0)
                                    toPoint:NSMakePoint(10, 10) radius:2];
    if (arcTo.elementCount < 2)
        return 10;
    [bridge removeAllPoints];
    if (!bridge.empty)
        return 4;
    return 0;
}
