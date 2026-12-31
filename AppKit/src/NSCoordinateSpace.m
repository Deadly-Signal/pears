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
    // TODO: Match every NSAlignmentOptions edge rule; current behavior rounds outward.
    (void)options;
    NSRect r = [self convertRectToBacking:rect];
    CGFloat x0=floor(NSMinX(r)), y0=floor(NSMinY(r)), x1=ceil(NSMaxX(r)), y1=ceil(NSMaxY(r));
    return [self convertRectFromBacking:NSMakeRect(x0,y0,x1-x0,y1-y0)];
}
@end
