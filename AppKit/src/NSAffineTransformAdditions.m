// SPDX-License-Identifier: MIT
#import <AppKit/NSAffineTransform.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSGraphicsContext.h>
#import <math.h>

static NSAffineTransform *PearsTransformWithMatrix(CGAffineTransform matrix)
{
    NSAffineTransform *transform = [NSAffineTransform transform];
    NSAffineTransformStruct storage = {
        .m11 = (CGFloat)matrix.a, .m12 = (CGFloat)matrix.b,
        .m21 = (CGFloat)matrix.c, .m22 = (CGFloat)matrix.d,
        .tX = (CGFloat)matrix.tx, .tY = (CGFloat)matrix.ty
    };
    [transform setTransformStruct:storage];
    return transform;
}

static CGAffineTransform PearsMatrixForTransform(NSAffineTransform *transform)
{
    NSAffineTransformStruct storage = [transform transformStruct];
    return CGAffineTransformMake((CGFloat)storage.m11, (CGFloat)storage.m12,
                                 (CGFloat)storage.m21, (CGFloat)storage.m22,
                                 (CGFloat)storage.tX, (CGFloat)storage.tY);
}

static BOOL PearsNearlyEqual(double lhs, double rhs)
{
    return fabs(lhs - rhs) <= 1e-9;
}

@implementation NSAffineTransform (NSAppKitAdditions)

+ (NSAffineTransform *)transformWithCGAffineTransform:(CGAffineTransform)transform
{
    return PearsTransformWithMatrix(transform);
}

- (CGAffineTransform)CGAffineTransform
{
    return PearsMatrixForTransform(self);
}

- (void)setCGAffineTransform:(CGAffineTransform)transform
{
    [self setTransformStruct:(NSAffineTransformStruct){
        .m11 = (CGFloat)transform.a, .m12 = (CGFloat)transform.b,
        .m21 = (CGFloat)transform.c, .m22 = (CGFloat)transform.d,
        .tX = (CGFloat)transform.tx, .tY = (CGFloat)transform.ty
    }];
}

- (BOOL)isIdentity
{
    NSAffineTransformStruct m = [self transformStruct];
    return PearsNearlyEqual(m.m11, 1.0) && PearsNearlyEqual(m.m12, 0.0) &&
           PearsNearlyEqual(m.m21, 0.0) && PearsNearlyEqual(m.m22, 1.0) &&
           PearsNearlyEqual(m.tX, 0.0) && PearsNearlyEqual(m.tY, 0.0);
}

- (BOOL)isRectilinear
{
    NSAffineTransformStruct m = [self transformStruct];
    // A rectilinear transform may preserve the axes or exchange them (a
    // quarter-turn); translations and reflections do not affect this test.
    BOOL preservesAxes = PearsNearlyEqual(m.m12, 0.0) &&
        PearsNearlyEqual(m.m21, 0.0);
    BOOL exchangesAxes = PearsNearlyEqual(m.m11, 0.0) &&
        PearsNearlyEqual(m.m22, 0.0);
    return preservesAxes || exchangesAxes;
}

- (BOOL)isSingular
{
    NSAffineTransformStruct m = [self transformStruct];
    double determinant = m.m11 * m.m22 - m.m12 * m.m21;
    return !isfinite(determinant) || determinant == 0.0;
}

- (void)reset
{
    [self setTransformStruct:(NSAffineTransformStruct){
        .m11 = 1.0, .m12 = 0.0, .m21 = 0.0,
        .m22 = 1.0, .tX = 0.0, .tY = 0.0
    }];
}

- (void)set
{
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;
    CGAffineTransform desired = PearsMatrixForTransform(self);
    CGAffineTransform current = CGContextGetCTM(context);
    CGAffineTransform inverse = CGAffineTransformInvert(current);
    if (CGAffineTransformIsIdentity(inverse))
        CGContextConcatCTM(context, desired);
    else
        CGContextConcatCTM(context,
            CGAffineTransformConcat(desired, inverse));
}

- (void)concat
{
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    if (context == NULL)
        return;
    CGContextConcatCTM(context, PearsMatrixForTransform(self));
}

- (NSPoint)inverseTransformPoint:(NSPoint)point
{
    CGAffineTransform inverse = CGAffineTransformInvert(PearsMatrixForTransform(self));
    if ([self isSingular] || !isfinite(inverse.a) || !isfinite(inverse.b) ||
        !isfinite(inverse.c) || !isfinite(inverse.d) ||
        !isfinite(inverse.tx) || !isfinite(inverse.ty))
        return point;
    return CGPointApplyAffineTransform(point, inverse);
}

- (NSSize)inverseTransformSize:(NSSize)size
{
    CGAffineTransform inverse = CGAffineTransformInvert(PearsMatrixForTransform(self));
    if ([self isSingular] || !isfinite(inverse.a) || !isfinite(inverse.b) ||
        !isfinite(inverse.c) || !isfinite(inverse.d))
        return size;
    return CGSizeApplyAffineTransform(size, inverse);
}

- (NSRect)inverseTransformRect:(NSRect)rect
{
    if ([self isSingular])
        return rect;
    CGAffineTransform inverse = CGAffineTransformInvert(PearsMatrixForTransform(self));
    if (!isfinite(inverse.a) || !isfinite(inverse.b) ||
        !isfinite(inverse.c) || !isfinite(inverse.d) ||
        !isfinite(inverse.tx) || !isfinite(inverse.ty))
        return rect;
    NSAffineTransform *transform = PearsTransformWithMatrix(inverse);
    return [transform transformRect:rect];
}

- (NSRect)transformRect:(NSRect)rect
{
    NSPoint corners[4] = {
        [self transformPoint:NSMakePoint(NSMinX(rect), NSMinY(rect))],
        [self transformPoint:NSMakePoint(NSMaxX(rect), NSMinY(rect))],
        [self transformPoint:NSMakePoint(NSMinX(rect), NSMaxY(rect))],
        [self transformPoint:NSMakePoint(NSMaxX(rect), NSMaxY(rect))]
    };
    double minX = corners[0].x, maxX = corners[0].x;
    double minY = corners[0].y, maxY = corners[0].y;
    for (NSUInteger index = 1; index < 4; ++index) {
        minX = fmin(minX, corners[index].x);
        maxX = fmax(maxX, corners[index].x);
        minY = fmin(minY, corners[index].y);
        maxY = fmax(maxY, corners[index].y);
    }
    return NSMakeRect(minX, minY, maxX - minX, maxY - minY);
}

- (NSBezierPath *)transformBezierPath:(NSBezierPath *)path
{
    if (path == nil)
        return nil;
    NSBezierPath *copy = [path copy];
    [copy transformUsingAffineTransform:self];
    return copy;
}

@end
