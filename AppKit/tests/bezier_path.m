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
    return valid ? 0 : 1;
}
