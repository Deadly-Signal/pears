// SPDX-License-Identifier: MIT
#import <AppKit/NSCoordinateSpace.h>
#import <objc/runtime.h>
#import <math.h>
@interface PearsCoordinateValues : NSObject
@property NSRect bounds;
@property CGFloat scale;
@property BOOL flipped;
@end
@implementation PearsCoordinateValues @end
static char PearsCoordinateKey;
static PearsCoordinateValues *PearsValues(NSCoordinateSpace *space) {
    PearsCoordinateValues *v = objc_getAssociatedObject(space, &PearsCoordinateKey);
    if (!v) {
        v = [PearsCoordinateValues new]; v.bounds = NSZeroRect; v.scale = 1.0;
        objc_setAssociatedObject(space, &PearsCoordinateKey, v, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return v;
}
@implementation NSCoordinateSpace
+ (instancetype)coordinateSpaceWithBackingScaleFactor:(CGFloat)factor bounds:(NSRect)bounds flipped:(BOOL)flipped {
    NSCoordinateSpace *space = [[self alloc] init];
    PearsCoordinateValues *v = PearsValues(space);
    v.bounds = bounds; v.scale = factor > 0.0 ? factor : 1.0; v.flipped = flipped;
    return space;
}
- (NSRect)bounds { return PearsValues(self).bounds; }
- (BOOL)isFlipped { return PearsValues(self).flipped; }
- (CGFloat)backingScaleFactor { return PearsValues(self).scale; }
- (NSRect)convertRectToBacking:(NSRect)rect {
    CGFloat s = self.backingScaleFactor;
    return NSMakeRect(rect.origin.x*s, rect.origin.y*s, rect.size.width*s, rect.size.height*s);
}
- (NSRect)convertRectFromBacking:(NSRect)rect {
    CGFloat s = self.backingScaleFactor;
    return NSMakeRect(rect.origin.x/s, rect.origin.y/s, rect.size.width/s, rect.size.height/s);
}
- (NSSize)convertSizeToBacking:(NSSize)size {
    CGFloat s = self.backingScaleFactor;
    return NSMakeSize(size.width*s, size.height*s);
}
- (NSRect)backingAlignedRect:(NSRect)rect options:(NSUInteger)options {
    if (!isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height))
        return rect;
    NSRect r = [self convertRectToBacking:rect];
    const NSUInteger minXInward = 1UL << 0;
    const NSUInteger minYInward = 1UL << 1;
    const NSUInteger maxXInward = 1UL << 2;
    const NSUInteger maxYInward = 1UL << 3;
    const NSUInteger minXOutward = 1UL << 4;
    const NSUInteger minYOutward = 1UL << 5;
    const NSUInteger maxXOutward = 1UL << 6;
    const NSUInteger maxYOutward = 1UL << 7;
    CGFloat x0 = options & minXInward ? ceil(NSMinX(r)) :
        (options & minXOutward ? floor(NSMinX(r)) : nearbyint(NSMinX(r)));
    CGFloat y0 = options & minYInward ? ceil(NSMinY(r)) :
        (options & minYOutward ? floor(NSMinY(r)) : nearbyint(NSMinY(r)));
    CGFloat x1 = options & maxXInward ? floor(NSMaxX(r)) :
        (options & maxXOutward ? ceil(NSMaxX(r)) : nearbyint(NSMaxX(r)));
    CGFloat y1 = options & maxYInward ? floor(NSMaxY(r)) :
        (options & maxYOutward ? ceil(NSMaxY(r)) : nearbyint(NSMaxY(r)));
    return [self convertRectFromBacking:NSMakeRect(x0,y0,x1-x0,y1-y0)];
}
@end
