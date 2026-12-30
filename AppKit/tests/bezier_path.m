// SPDX-License-Identifier: MIT
#import <AppKit/NSBezierPath.h>

int main(void)
{
    if (![NSBezierPath supportsSecureCoding])
        return 2;

    NSBezierPath *path = [NSBezierPath bezierPath];
    [path moveToPoint:NSMakePoint(2, 3)];
    [path lineToPoint:NSMakePoint(8, 3)];
    [path curveToPoint:NSMakePoint(8, 9)
         controlPoint1:NSMakePoint(9, 5)
         controlPoint2:NSMakePoint(9, 7)];
    [path closePath];
    [path appendBezierPathWithRect:NSMakeRect(20, 30, 4, 5)];

    NSRect bounds = path.bounds;
    CGPathRef bridge = path.CGPath;
    int valid = !path.empty && path.elementCount >= 5 &&
        bounds.origin.x == 2 && bounds.origin.y == 3 &&
        bridge != NULL && !CGPathIsEmpty(bridge);
    if (bridge != NULL)
        CGPathRelease(bridge);
    if (!valid)
        return 1;

    NSBezierPath *hitPath = [NSBezierPath bezierPathWithRect:
        NSMakeRect(10, 20, 30, 40)];
    if (![hitPath containsPoint:NSMakePoint(15, 25)] ||
        [hitPath containsPoint:NSMakePoint(45, 25)] ||
        [hitPath containsPoint:NSMakePoint(9, 25)] ||
        [hitPath containsPoint:NSMakePoint(NAN, 25)])
        return 14;
    [hitPath removeAllPoints];
    if ([hitPath containsPoint:NSMakePoint(15, 25)])
        return 15;

    NSBezierPath *holePath = [NSBezierPath bezierPath];
    [holePath appendBezierPathWithRect:NSMakeRect(0, 0, 20, 20)];
    [holePath appendBezierPathWithRect:NSMakeRect(5, 5, 10, 10)];
    if (![holePath containsPoint:NSMakePoint(10, 10)])
        return 16;
    holePath.windingRule = NSEvenOddWindingRule;
    if ([holePath containsPoint:NSMakePoint(10, 10)] ||
        ![holePath containsPoint:NSMakePoint(2, 2)])
        return 17;

    NSBezierPath *flattened = path.bezierPathByFlatteningPath;
    if (flattened == nil || flattened == path ||
        flattened.elementCount <= path.elementCount ||
        flattened.bounds.origin.x != bounds.origin.x ||
        flattened.bounds.origin.y != bounds.origin.y ||
        flattened.windingRule != path.windingRule)
        return 12;
    for (long long index = 0; index < flattened.elementCount; ++index) {
        if ([flattened elementAtIndex:index] == NSCurveToBezierPathElement)
            return 13;
    }

    NSPoint points[3] = { NSZeroPoint, NSZeroPoint, NSZeroPoint };
    if ([path elementAtIndex:0 associatedPoints:points] !=
            NSMoveToBezierPathElement ||
        points[0].x != 2 || points[0].y != 3 ||
        [path elementAtIndex:1 associatedPoints:points] !=
            NSLineToBezierPathElement ||
        points[0].x != 8 || points[0].y != 3 ||
        [path elementAtIndex:2 associatedPoints:points] !=
            NSCurveToBezierPathElement ||
        points[0].x != 9 || points[0].y != 5 ||
        points[1].x != 9 || points[1].y != 7 ||
        points[2].x != 8 || points[2].y != 9 ||
        [path elementAtIndex:2 associatedPoints:points] !=
            NSCurveToBezierPathElement ||
        points[0].x != 9 || points[1].y != 7 || points[2].x != 8 ||
        [path elementAtIndex:3] != NSClosePathBezierPathElement ||
        [path elementAtIndex:-1] != NSClosePathBezierPathElement ||
        [path elementAtIndex:path.elementCount] != NSClosePathBezierPathElement)
        return 7;

    NSBezierPath *cachePath = [NSBezierPath bezierPath];
    [cachePath moveToPoint:NSMakePoint(1, 2)];
    [cachePath lineToPoint:NSMakePoint(3, 4)];
    if ([cachePath elementAtIndex:1 associatedPoints:points] !=
            NSLineToBezierPathElement ||
        points[0].x != 3 || points[0].y != 4)
        return 10;
    [cachePath removeAllPoints];
    [cachePath moveToPoint:NSMakePoint(6, 7)];
    if (cachePath.elementCount != 1 ||
        [cachePath elementAtIndex:0 associatedPoints:points] !=
            NSMoveToBezierPathElement ||
        points[0].x != 6 || points[0].y != 7)
        return 11;

    if (path.windingRule != NSNonZeroWindingRule)
        return 8;
    path.windingRule = NSEvenOddWindingRule;
    if (path.windingRule != NSEvenOddWindingRule)
        return 9;
    path.windingRule = NSNonZeroWindingRule;

    double dash[] = { 4.0, 2.0, 1.5 };
    [path setLineDash:dash count:3 phase:0.75];
    dash[0] = 99.0;
    double storedDash[3] = {0.0, 0.0, 0.0};
    long long storedCount = 0;
    double storedPhase = 0.0;
    [path getLineDash:storedDash count:&storedCount phase:&storedPhase];
    if (storedCount != 3 || storedPhase != 0.75 || storedDash[0] != 4.0 ||
        storedDash[1] != 2.0 || storedDash[2] != 1.5)
        return 3;

    NSBezierPath *copy = [path copy];
    double copiedDash[3] = {0.0, 0.0, 0.0};
    long long copiedCount = 0;
    double copiedPhase = 0.0;
    [copy getLineDash:copiedDash count:&copiedCount phase:&copiedPhase];
    if (copiedCount != storedCount || copiedPhase != storedPhase ||
        copiedDash[0] != storedDash[0] || copiedDash[1] != storedDash[1] ||
        copiedDash[2] != storedDash[2])
        return 4;

    const double invalidDash[] = { 3.0, -1.0 };
    [path setLineDash:invalidDash count:2 phase:0.0];
    [path getLineDash:storedDash count:&storedCount phase:&storedPhase];
    if (storedCount != 3 || storedPhase != 0.75 || storedDash[0] != 4.0)
        return 5;

    [path setLineDash:NULL count:0 phase:0.0];
    [path getLineDash:NULL count:&storedCount phase:&storedPhase];
    if (storedCount != 0 || storedPhase != 0.0)
        return 6;
    return 0;
}
