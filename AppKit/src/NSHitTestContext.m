// SPDX-License-Identifier: MIT
#import <AppKit/NSHitTestContext.h>
#import <math.h>
@implementation NSHitTestContext
+ (instancetype)contextWithPoint:(NSPoint)point radius:(double)radius { return [[self alloc] initWithPoint:point radius:radius]; }
- (instancetype)initWithPoint:(NSPoint)point radius:(double)radius {
    if ((self=[super init])) { _point=point; _radius=fmax(0.0,radius); } return self;
}
- (NSPoint)point { return _point; }
- (double)radius { return _radius; }
- (BOOL)containsPoint:(NSPoint)point { double dx=point.x-_point.x,dy=point.y-_point.y; return dx*dx+dy*dy<=_radius*_radius; }
- (BOOL)intersectsRect:(NSRect)rect {
    double x=fmax(NSMinX(rect),fmin(_point.x,NSMaxX(rect)));
    double y=fmax(NSMinY(rect),fmin(_point.y,NSMaxY(rect)));
    double dx=x-_point.x,dy=y-_point.y; return dx*dx+dy*dy<=_radius*_radius;
}
@end
