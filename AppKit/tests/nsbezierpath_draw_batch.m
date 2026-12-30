// SPDX-License-Identifier: MIT
#import <AppKit/NSBezierPath.h>
#include <math.h>

int main(void)
{
    NSBezierPath *path = [NSBezierPath bezierPath];
    NSPoint points[] = { NSMakePoint(0, 1), NSMakePoint(4, 5), NSMakePoint(8, 1) };
    [path appendBezierPathWithPoints:points count:3];
    if (path.elementCount != 3 || ![path containsPoint:NSMakePoint(4, 3)])
        return 1;
    NSRect before = path.bounds;
    if (before.origin.x != 0 || before.size.width != 8)
        return 2;
    [path appendBezierPathWithOvalInRect:NSMakeRect(10, 10, 6, 4)];
    if (path.elementCount <= 3 || path.bounds.size.width < 16)
        return 3;
    NSBezierPath *flattened = path.bezierPathByFlatteningPath;
    if (flattened == nil || flattened.elementCount < path.elementCount)
        return 4;
    return 0;
}
