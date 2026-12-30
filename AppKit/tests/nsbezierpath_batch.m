// SPDX-License-Identifier: MIT
#import <AppKit/NSBezierPath.h>
#include <math.h>

static int CheckReversedSubpaths(void)
{
    NSBezierPath *path = [NSBezierPath bezierPath];
    [path moveToPoint:NSMakePoint(0, 0)];
    [path curveToPoint:NSMakePoint(6, 0)
         controlPoint1:NSMakePoint(1, 4) controlPoint2:NSMakePoint(5, 4)];
    [path closePath];
    [path moveToPoint:NSMakePoint(20, 2)];
    [path lineToPoint:NSMakePoint(24, 2)];
    [path lineToPoint:NSMakePoint(24, 6)];

    NSBezierPath *reverse = path.bezierPathByReversingPath;
    NSPoint points[3] = { NSZeroPoint, NSZeroPoint, NSZeroPoint };
    if (reverse.elementCount != path.elementCount ||
        [reverse elementAtIndex:0 associatedPoints:points] !=
            NSMoveToBezierPathElement ||
        points[0].x != 24 || points[0].y != 6 ||
        [reverse elementAtIndex:1 associatedPoints:points] !=
            NSLineToBezierPathElement ||
        points[0].x != 24 || points[0].y != 2 ||
        [reverse elementAtIndex:2 associatedPoints:points] !=
            NSLineToBezierPathElement ||
        points[0].x != 20 || points[0].y != 2 ||
        [reverse elementAtIndex:3] != NSMoveToBezierPathElement)
        return 1;
    long long closeCount = 0;
    for (long long index = 0; index < reverse.elementCount; ++index)
        closeCount += [reverse elementAtIndex:index] == NSClosePathBezierPathElement;
    return closeCount == 1 ? 0 : 2;
}

int main(void)
{
    if (CheckReversedSubpaths() != 0)
        return 1;

    NSBezierPath *path = [NSBezierPath bezierPath];
    [path moveToPoint:NSMakePoint(1, 1)];
    [path curveToPoint:NSMakePoint(9, 1)
         controlPoint1:NSMakePoint(2, 8) controlPoint2:NSMakePoint(8, 8)];
    path.flatness = 0.2;
    NSBezierPath *flat = path.bezierPathByFlatteningPath;
    if (flat == nil || flat.elementCount <= path.elementCount ||
        flat.bounds.origin.x != path.bounds.origin.x ||
        flat.bounds.size.width != path.bounds.size.width)
        return 2;

    CGPathRef copied = path.CGPath;
    NSBezierPath *bridged = [NSBezierPath bezierPathWithCGPath:copied];
    CGPathRelease(copied);
    if (bridged.elementCount != path.elementCount)
        return 3;
    NSBezierPath *contained = [NSBezierPath bezierPathWithRect:
        NSMakeRect(0, 0, 10, 10)];
    if (![contained containsPoint:NSMakePoint(5, 5)] ||
        [contained containsPoint:NSMakePoint(10, 5)] ||
        [contained containsPoint:NSMakePoint(NAN, 5)])
        return 4;
    return 0;
}
