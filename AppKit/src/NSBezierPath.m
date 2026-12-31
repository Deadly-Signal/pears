// SPDX-License-Identifier: MIT
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSGraphicsContext.h>
#import <CoreGraphics/CGContext.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <limits.h>
#include <stdint.h>

@interface NSAffineTransform : NSObject
- (NSPoint)transformPoint:(NSPoint)point;
@end

// Store path commands as scalar records rather than archiving a private
// CoreGraphics object, so decoding never instantiates untrusted classes.
typedef struct {
    uint32_t type;
    uint32_t reserved;
    double points[6];
} NSBezierPathArchiveElement;

typedef struct {
    NSBezierPathArchiveElement *elements;
    size_t count;
    size_t capacity;
    BOOL failed;
} NSBezierPathArchiveBuilder;

static size_t NSBezierPathPointCount(CGPathElementType type)
{
    switch (type) {
    case kCGPathElementMoveToPoint:
    case kCGPathElementAddLineToPoint:
        return 1;
    case kCGPathElementAddQuadCurveToPoint:
        return 2;
    case kCGPathElementAddCurveToPoint:
        return 3;
    case kCGPathElementCloseSubpath:
        return 0;
    }
    return 0;
}

static CGBlendMode NSBezierPathBlendMode(unsigned long long operation)
{
    switch (operation) {
    case NSCompositeClear: return kCGBlendModeClear;
    case NSCompositeCopy: return kCGBlendModeCopy;
    case NSCompositeSourceOver: return kCGBlendModeNormal;
    case NSCompositeSourceIn: return kCGBlendModeSourceIn;
    case NSCompositeSourceOut: return kCGBlendModeSourceOut;
    case NSCompositeSourceAtop: return kCGBlendModeSourceAtop;
    case NSCompositeDestinationOver: return kCGBlendModeDestinationOver;
    case NSCompositeDestinationIn: return kCGBlendModeDestinationIn;
    case NSCompositeDestinationOut: return kCGBlendModeDestinationOut;
    case NSCompositeDestinationAtop: return kCGBlendModeDestinationAtop;
    case NSCompositeXOR: return kCGBlendModeXOR;
    case NSCompositePlusDarker: return kCGBlendModePlusDarker;
    case NSCompositePlusLighter: return kCGBlendModePlusLighter;
    default: return kCGBlendModeNormal;
    }
}

static void NSBezierPathAppendArchiveElement(void *info,
                                             const CGPathElement *element)
{
    NSBezierPathArchiveBuilder *builder = info;
    if (builder->failed)
        return;
    if (builder->count == builder->capacity) {
        size_t capacity = builder->capacity == 0 ? 8 : builder->capacity * 2;
        if (capacity < builder->capacity ||
            capacity > SIZE_MAX / sizeof(*builder->elements)) {
            builder->failed = YES;
            return;
        }
        NSBezierPathArchiveElement *elements =
            realloc(builder->elements, capacity * sizeof(*elements));
        if (elements == NULL) {
            builder->failed = YES;
            return;
        }
        builder->elements = elements;
        builder->capacity = capacity;
    }

    NSBezierPathArchiveElement *record = &builder->elements[builder->count++];
    record->type = (uint32_t)element->type;
    record->reserved = 0;
    size_t pointCount = NSBezierPathPointCount(element->type);
    for (size_t index = 0; index < pointCount; ++index) {
        record->points[index * 2] = element->points[index].x;
        record->points[index * 2 + 1] = element->points[index].y;
    }
}

static void NSBezierPathCountElement(void *info, const CGPathElement *element)
{
    (void)element;
    ++*(long long *)info;
}

typedef struct {
    CGMutablePathRef path;
    const CGAffineTransform *transform;
    BOOL failed;
} NSBezierPathTransformContext;

static void NSBezierPathAppendTransformedElement(void *info,
                                                 const CGPathElement *element)
{
    NSBezierPathTransformContext *context = info;
    if (context->failed)
        return;
    size_t pointCount = NSBezierPathPointCount(element->type);
    CGPoint points[3];
    for (size_t index = 0; index < pointCount; index++) {
        points[index] = CGPointApplyAffineTransform(element->points[index],
                                                    *context->transform);
        if (!isfinite(points[index].x) || !isfinite(points[index].y)) {
            context->failed = YES;
            return;
        }
    }
    switch (element->type) {
    case kCGPathElementMoveToPoint:
        CGPathMoveToPoint(context->path, NULL, points[0].x, points[0].y);
        break;
    case kCGPathElementAddLineToPoint:
        CGPathAddLineToPoint(context->path, NULL, points[0].x, points[0].y);
        break;
    case kCGPathElementAddQuadCurveToPoint:
        CGPathAddQuadCurveToPoint(context->path, NULL, points[0].x, points[0].y,
                                  points[1].x, points[1].y);
        break;
    case kCGPathElementAddCurveToPoint:
        CGPathAddCurveToPoint(context->path, NULL, points[0].x, points[0].y,
                              points[1].x, points[1].y,
                              points[2].x, points[2].y);
        break;
    case kCGPathElementCloseSubpath:
        CGPathCloseSubpath(context->path);
        break;
    }
}

// Convert cubic segments into line segments using adaptive De Casteljau
// subdivision. The limit bounds work for pathological or non-finite geometry.
static double NSBezierPathDistanceFromLine(NSPoint point, NSPoint start,
                                           NSPoint end)
{
    double dx = end.x - start.x;
    double dy = end.y - start.y;
    double length = hypot(dx, dy);
    if (length == 0.0)
        return hypot(point.x - start.x, point.y - start.y);
    return fabs(dy * point.x - dx * point.y + end.x * start.y -
                end.y * start.x) / length;
}

static void NSBezierPathFlattenCubic(NSBezierPath *path, NSPoint start,
                                     NSPoint control1, NSPoint control2,
                                     NSPoint end, double tolerance,
                                     unsigned int depth)
{
    double error = fmax(NSBezierPathDistanceFromLine(control1, start, end),
                        NSBezierPathDistanceFromLine(control2, start, end));
    if (depth == 0 || !isfinite(error) || error <= tolerance) {
        [path lineToPoint:end];
        return;
    }

    NSPoint firstMid = NSMakePoint((start.x + control1.x) * 0.5,
                                   (start.y + control1.y) * 0.5);
    NSPoint controlMid = NSMakePoint((control1.x + control2.x) * 0.5,
                                     (control1.y + control2.y) * 0.5);
    NSPoint lastMid = NSMakePoint((control2.x + end.x) * 0.5,
                                  (control2.y + end.y) * 0.5);
    NSPoint leftMid = NSMakePoint((firstMid.x + controlMid.x) * 0.5,
                                  (firstMid.y + controlMid.y) * 0.5);
    NSPoint rightMid = NSMakePoint((controlMid.x + lastMid.x) * 0.5,
                                   (controlMid.y + lastMid.y) * 0.5);
    NSPoint midpoint = NSMakePoint((leftMid.x + rightMid.x) * 0.5,
                                   (leftMid.y + rightMid.y) * 0.5);
    NSBezierPathFlattenCubic(path, start, firstMid, leftMid, midpoint,
                             tolerance, depth - 1);
    NSBezierPathFlattenCubic(path, midpoint, rightMid, lastMid, end,
                             tolerance, depth - 1);
}

typedef struct {
    NSBezierPath *path;
    NSPoint current;
    NSPoint subpathStart;
    double tolerance;
} NSBezierPathFlattenContext;

static void NSBezierPathFlattenElement(void *info, const CGPathElement *element)
{
    NSBezierPathFlattenContext *context = info;
    switch (element->type) {
    case kCGPathElementMoveToPoint:
        context->current = element->points[0];
        context->subpathStart = context->current;
        [context->path moveToPoint:context->current];
        break;
    case kCGPathElementAddLineToPoint:
        context->current = element->points[0];
        [context->path lineToPoint:context->current];
        break;
    case kCGPathElementAddQuadCurveToPoint: {
        NSPoint start = context->current;
        NSPoint control = element->points[0];
        NSPoint end = element->points[1];
        NSPoint control1 = NSMakePoint(start.x + (control.x - start.x) * (2.0 / 3.0),
                                       start.y + (control.y - start.y) * (2.0 / 3.0));
        NSPoint control2 = NSMakePoint(end.x + (control.x - end.x) * (2.0 / 3.0),
                                       end.y + (control.y - end.y) * (2.0 / 3.0));
        NSBezierPathFlattenCubic(context->path, start, control1, control2,
                                 end, context->tolerance, 12);
        context->current = end;
        break;
    }
    case kCGPathElementAddCurveToPoint:
        NSBezierPathFlattenCubic(context->path, context->current,
                                 element->points[0], element->points[1],
                                 element->points[2], context->tolerance, 12);
        context->current = element->points[2];
        break;
    case kCGPathElementCloseSubpath:
        [context->path closePath];
        context->current = context->subpathStart;
        break;
    }
}

typedef struct {
    long long target;
    long long current;
    NSBezierPathElement type;
    NSPoint points[3];
} NSBezierPathElementLookup;

// Tahoe's local cache is an array of one 64-bit element value followed by
// three points (0x38 bytes per entry). The public ivar remains opaque here.
typedef struct {
    uint64_t type;
    NSPoint points[3];
} NSBezierPathCachedElement;

typedef struct {
    NSBezierPathCachedElement *elements;
    size_t count;
    size_t capacity;
    BOOL failed;
} NSBezierPathElementCacheBuilder;

static void NSBezierPathCacheElement(void *info, const CGPathElement *element)
{
    NSBezierPathElementCacheBuilder *builder = info;
    if (builder->failed)
        return;
    if (builder->count == builder->capacity) {
        size_t capacity = builder->capacity == 0 ? 8 : builder->capacity * 2;
        if (capacity < builder->capacity ||
            capacity > SIZE_MAX / sizeof(*builder->elements)) {
            builder->failed = YES;
            return;
        }
        NSBezierPathCachedElement *elements =
            realloc(builder->elements, capacity * sizeof(*elements));
        if (elements == NULL) {
            builder->failed = YES;
            return;
        }
        builder->elements = elements;
        builder->capacity = capacity;
    }

    NSBezierPathCachedElement *cached = &builder->elements[builder->count++];
    cached->type = (uint64_t)element->type;
    cached->points[0] = NSZeroPoint;
    cached->points[1] = NSZeroPoint;
    cached->points[2] = NSZeroPoint;
    size_t pointCount = NSBezierPathPointCount(element->type);
    for (size_t point = 0; point < pointCount; ++point)
        cached->points[point] = element->points[point];
}

static NSBezierPathCachedElement *NSBezierPathBuildElementCache(
    CGPathRef path, size_t *count)
{
    NSBezierPathElementCacheBuilder builder = {0};
    if (path != NULL)
        CGPathApply(path, &builder, NSBezierPathCacheElement);
    if (builder.failed) {
        free(builder.elements);
        *count = 0;
        return NULL;
    }
    *count = builder.count;
    return builder.elements;
}

@implementation NSBezierPath

+ (instancetype)bezierPath { return [[self alloc] init]; }
+ (BOOL)supportsSecureCoding { return YES; }

+ (instancetype)bezierPathWithRect:(NSRect)rect
{
    NSBezierPath *path = [[self alloc] init];
    [path appendBezierPathWithRect:rect];
    return path;
}

+ (instancetype)bezierPathWithCGPath:(CGPathRef)path
{
    NSBezierPath *result = [[self alloc] init];
    if (path != NULL)
        [result appendBezierPathWithCGPath:path];
    return result;
}

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _lineWidth = 1.0;
        _miterLimit = 10.0;
        _flatness = 0.6;
        _cgPath = (struct CGPath *)CGPathCreateMutable();
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self == nil)
        return nil;

    NSUInteger byteLength = 0;
    const uint8_t *bytes = [coder decodeBytesForKey:@"NSBezierPathElements"
                                      returnedLength:&byteLength];
    if ((byteLength != 0 && bytes == NULL) ||
        byteLength % sizeof(NSBezierPathArchiveElement) != 0)
        return nil;

    double width = [coder decodeDoubleForKey:@"NSBezierPathLineWidth"];
    double miter = [coder decodeDoubleForKey:@"NSBezierPathMiterLimit"];
    double flatness = [coder decodeDoubleForKey:@"NSBezierPathFlatness"];
    if (!isfinite(width) || !isfinite(miter) || !isfinite(flatness) ||
        width < 0.0 || miter < 0.0 || flatness < 0.0)
        return nil;

    size_t count = byteLength / sizeof(NSBezierPathArchiveElement);
    for (size_t index = 0; index < count; ++index) {
        NSBezierPathArchiveElement record;
        memcpy(&record, bytes + index * sizeof(record), sizeof(record));
        if (record.type > kCGPathElementCloseSubpath)
            return nil;

        CGPoint points[3];
        size_t pointCount = NSBezierPathPointCount((CGPathElementType)record.type);
        for (size_t point = 0; point < pointCount; ++point) {
            points[point].x = record.points[point * 2];
            points[point].y = record.points[point * 2 + 1];
            if (!isfinite(points[point].x) || !isfinite(points[point].y))
                return nil;
        }
        switch ((CGPathElementType)record.type) {
        case kCGPathElementMoveToPoint:
            [self moveToPoint:points[0]];
            break;
        case kCGPathElementAddLineToPoint:
            [self lineToPoint:points[0]];
            break;
        case kCGPathElementAddQuadCurveToPoint: {
            CGPoint start = self.currentPoint;
            CGPoint control1 = CGPointMake(
                start.x + (points[0].x - start.x) * (2.0 / 3.0),
                start.y + (points[0].y - start.y) * (2.0 / 3.0));
            CGPoint control2 = CGPointMake(
                points[1].x + (points[0].x - points[1].x) * (2.0 / 3.0),
                points[1].y + (points[0].y - points[1].y) * (2.0 / 3.0));
            [self curveToPoint:points[1] controlPoint1:control1
                 controlPoint2:control2];
            break;
        }
        case kCGPathElementAddCurveToPoint:
            [self curveToPoint:points[2] controlPoint1:points[0]
                 controlPoint2:points[1]];
            break;
        case kCGPathElementCloseSubpath:
            [self closePath];
            break;
        }
    }
    _lineWidth = width;
    _miterLimit = miter;
    _flatness = flatness;

    NSUInteger dashByteLength = 0;
    const uint8_t *dashBytes = [coder decodeBytesForKey:@"NSBezierPathLineDash"
                                        returnedLength:&dashByteLength];
    double dashPhase = [coder decodeDoubleForKey:@"NSBezierPathLineDashPhase"];
    if ((dashByteLength != 0 && dashBytes == NULL) ||
        dashByteLength % sizeof(double) != 0 || !isfinite(dashPhase))
        return nil;
    size_t dashCount = dashByteLength / sizeof(double);
    if (dashCount > (size_t)LLONG_MAX)
        return nil;
    if (dashCount == 0) {
        _dashedLinePhase = dashPhase;
    } else {
        double *dash = malloc(dashByteLength);
        if (dash == NULL)
            return nil;
        memcpy(dash, dashBytes, dashByteLength);
        [self setLineDash:dash count:(long long)dashCount phase:dashPhase];
        free(dash);
        if (_dashedLineCount != dashCount)
            return nil;
    }
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    NSBezierPathArchiveBuilder builder = {0};
    if (_cgPath != NULL)
        CGPathApply((CGPathRef)_cgPath, &builder,
                    NSBezierPathAppendArchiveElement);
    if (builder.failed) {
        free(builder.elements);
        return;
    }

    if (builder.count <= NSUIntegerMax / sizeof(*builder.elements)) {
        [coder encodeBytes:(const uint8_t *)builder.elements
                    length:builder.count * sizeof(*builder.elements)
                    forKey:@"NSBezierPathElements"];
        [coder encodeDouble:_lineWidth forKey:@"NSBezierPathLineWidth"];
        [coder encodeDouble:_miterLimit forKey:@"NSBezierPathMiterLimit"];
        [coder encodeDouble:_flatness forKey:@"NSBezierPathFlatness"];
        if (_dashedLineCount <= NSUIntegerMax / sizeof(double)) {
            [coder encodeBytes:(const uint8_t *)_dashedLinePattern
                        length:(NSUInteger)_dashedLineCount * sizeof(double)
                        forKey:@"NSBezierPathLineDash"];
            [coder encodeDouble:_dashedLinePhase forKey:@"NSBezierPathLineDashPhase"];
        }
    }
    free(builder.elements);
}

- (void)dealloc
{
    if (_cgPath != NULL)
        CGPathRelease((CGPathRef)_cgPath);
    if (_dashedLinePattern != NULL)
        free(_dashedLinePattern);
    if (_localPathCache != NULL)
        free(_localPathCache);
}

- (void)moveToPoint:(NSPoint)point
{
    if (_cgPath == NULL || !isfinite(point.x) || !isfinite(point.y)) return;
    CGPathMoveToPoint((CGMutablePathRef)_cgPath, NULL, point.x, point.y);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)lineToPoint:(NSPoint)point
{
    if (_cgPath == NULL || !isfinite(point.x) || !isfinite(point.y)) return;
    CGPathAddLineToPoint((CGMutablePathRef)_cgPath, NULL, point.x, point.y);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)curveToPoint:(NSPoint)point controlPoint1:(NSPoint)point1
       controlPoint2:(NSPoint)point2
{
    if (_cgPath == NULL || !isfinite(point.x) || !isfinite(point.y) ||
        !isfinite(point1.x) || !isfinite(point1.y) ||
        !isfinite(point2.x) || !isfinite(point2.y)) return;
    CGPathAddCurveToPoint((CGMutablePathRef)_cgPath, NULL, point1.x, point1.y,
                          point2.x, point2.y, point.x, point.y);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)appendBezierPathWithArcWithCenter:(NSPoint)center radius:(CGFloat)radius
                               startAngle:(CGFloat)startAngle
                                 endAngle:(CGFloat)endAngle
                                clockwise:(BOOL)clockwise
{
    if (_cgPath == NULL || !isfinite(center.x) || !isfinite(center.y) ||
        !isfinite(radius) || radius < 0.0 || !isfinite(startAngle) ||
        !isfinite(endAngle))
        return;
    double radiansPerDegree = M_PI / 180.0;
    CGPathAddArc((CGMutablePathRef)_cgPath, NULL, center.x, center.y, radius,
                 startAngle * radiansPerDegree, endAngle * radiansPerDegree,
                 clockwise);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)appendBezierPathWithArcFromPoint:(NSPoint)point1
                                 toPoint:(NSPoint)point2
                                  radius:(CGFloat)radius
{
    if (_cgPath == NULL || !isfinite(point1.x) || !isfinite(point1.y) ||
        !isfinite(point2.x) || !isfinite(point2.y) || !isfinite(radius) ||
        radius < 0.0)
        return;
    CGPathAddArcToPoint((CGMutablePathRef)_cgPath, NULL, point1.x, point1.y,
                        point2.x, point2.y, radius);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)closePath
{
    if (_cgPath == NULL) return;
    CGPathCloseSubpath((CGMutablePathRef)_cgPath);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)appendBezierPathWithRect:(NSRect)rect
{
    if (_cgPath == NULL || !isfinite(rect.origin.x) ||
        !isfinite(rect.origin.y) || !isfinite(rect.size.width) ||
        !isfinite(rect.size.height)) return;
    CGPathAddRect((CGMutablePathRef)_cgPath, NULL, rect);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)appendBezierPath:(NSBezierPath *)path
{
    if (_cgPath == NULL || path == nil || path->_cgPath == NULL) return;
    CGPathAddPath((CGMutablePathRef)_cgPath, NULL, (CGPathRef)path->_cgPath);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)appendBezierPathWithCGPath:(CGPathRef)path
{
    if (_cgPath == NULL || path == NULL) return;
    CGPathAddPath((CGMutablePathRef)_cgPath, NULL, path);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)appendBezierPathWithOvalInRect:(NSRect)rect
{
    if (_cgPath == NULL || !isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height))
        return;
    CGPathAddEllipseInRect((CGMutablePathRef)_cgPath, NULL, rect);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)appendBezierPathWithPoints:(const NSPoint *)points count:(long long)count
{
    if (_cgPath == NULL || points == NULL || count <= 0 ||
        (unsigned long long)count > SIZE_MAX / sizeof(*points))
        return;
    for (long long index = 0; index < count; ++index) {
        if (!isfinite(points[index].x) || !isfinite(points[index].y))
            return;
    }
    CGPathAddLines((CGMutablePathRef)_cgPath, NULL, points, (size_t)count);
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)setCGPath:(CGPathRef)path
{
    CGMutablePathRef replacement = path == NULL ? CGPathCreateMutable() :
        CGPathCreateMutableCopy(path);
    if (replacement == NULL) return;
    if (_cgPath != NULL) CGPathRelease((CGPathRef)_cgPath);
    _cgPath = (struct CGPath *)replacement;
    free(_localPathCache);
    _localPathCache = NULL;
}

- (void)transformUsingAffineTransform:(NSAffineTransform *)transform
{
    if (_cgPath == NULL || transform == nil) return;
    NSPoint origin = [transform transformPoint:NSZeroPoint];
    NSPoint xAxis = [transform transformPoint:NSMakePoint(1.0, 0.0)];
    NSPoint yAxis = [transform transformPoint:NSMakePoint(0.0, 1.0)];
    if (!isfinite(origin.x) || !isfinite(origin.y) ||
        !isfinite(xAxis.x) || !isfinite(xAxis.y) ||
        !isfinite(yAxis.x) || !isfinite(yAxis.y))
        return;
    CGAffineTransform matrix = CGAffineTransformMake(
        xAxis.x - origin.x, xAxis.y - origin.y,
        yAxis.x - origin.x, yAxis.y - origin.y, origin.x, origin.y);
    if (!isfinite(matrix.a) || !isfinite(matrix.b) ||
        !isfinite(matrix.c) || !isfinite(matrix.d) ||
        !isfinite(matrix.tx) || !isfinite(matrix.ty))
        return;
    CGMutablePathRef transformed = CGPathCreateMutable();
    if (transformed == NULL) return;
    NSBezierPathTransformContext context = {
        .path = transformed,
        .transform = &matrix,
        .failed = NO
    };
    CGPathApply((CGPathRef)_cgPath, &context,
                NSBezierPathAppendTransformedElement);
    if (context.failed) {
        CGPathRelease(transformed);
        return;
    }
    CGPathRelease((CGPathRef)_cgPath);
    _cgPath = (struct CGPath *)transformed;
    free(_localPathCache);
    _localPathCache = NULL;
}

- (NSBezierPath *)bezierPathByReversingPath
{
    NSBezierPath *result = [[[self class] alloc] init];
    if (result == nil || _cgPath == NULL) return result;
    size_t count = 0;
    NSBezierPathCachedElement *elements =
        NSBezierPathBuildElementCache((CGPathRef)_cgPath, &count);
    if (count == 0 || elements == NULL) {
        free(elements);
        return result;
    }
    size_t subpathEnd = count;
    while (subpathEnd > 0) {
        size_t subpathStartIndex = subpathEnd - 1;
        while (subpathStartIndex > 0 &&
               elements[subpathStartIndex].type != kCGPathElementMoveToPoint)
            --subpathStartIndex;
        if (elements[subpathStartIndex].type != kCGPathElementMoveToPoint)
            break;

        NSPoint start = elements[subpathStartIndex].points[0];
        size_t firstSegment = subpathStartIndex + 1;
        BOOL closed = subpathEnd > firstSegment &&
            elements[subpathEnd - 1].type == kCGPathElementCloseSubpath;
        size_t segmentEnd = closed ? subpathEnd - 1 : subpathEnd;
        NSPoint endpoint = start;
        if (segmentEnd > firstSegment) {
            NSBezierPathCachedElement last = elements[segmentEnd - 1];
            switch ((CGPathElementType)last.type) {
            case kCGPathElementAddLineToPoint:
                endpoint = last.points[0];
                break;
            case kCGPathElementAddCurveToPoint:
                endpoint = last.points[2];
                break;
            default:
                break;
            }
        }

        [result moveToPoint:closed ? start : endpoint];
        if (closed) {
            // The implicit closing edge is the first reversed segment.
            if (!CGPointEqualToPoint(endpoint, start))
                [result lineToPoint:endpoint];
        }
        for (size_t offset = segmentEnd; offset > firstSegment; --offset) {
            NSBezierPathCachedElement element = elements[offset - 1];
            NSPoint segmentStart = start;
            if (offset - 1 > firstSegment) {
                NSBezierPathCachedElement prior = elements[offset - 2];
                if (prior.type == kCGPathElementAddLineToPoint)
                    segmentStart = prior.points[0];
                else if (prior.type == kCGPathElementAddCurveToPoint)
                    segmentStart = prior.points[2];
            }
            if (element.type == kCGPathElementAddLineToPoint) {
                [result lineToPoint:segmentStart];
            } else if (element.type == kCGPathElementAddCurveToPoint) {
                [result curveToPoint:segmentStart
                       controlPoint1:element.points[1]
                       controlPoint2:element.points[0]];
            }
        }
        if (closed)
            [result closePath];
        subpathEnd = subpathStartIndex;
    }
    free(elements);
    result.lineWidth = _lineWidth;
    result.miterLimit = _miterLimit;
    result.flatness = _flatness;
    result.windingRule = self.windingRule;
    result.lineCapStyle = self.lineCapStyle;
    result.lineJoinStyle = self.lineJoinStyle;
    return result;
}

- (void)removeAllPoints
{
    if (_cgPath != NULL)
        CGPathRelease((CGPathRef)_cgPath);
    _cgPath = (struct CGPath *)CGPathCreateMutable();
    free(_localPathCache);
    _localPathCache = NULL;
}

- (CGPathRef)CGPath
{
    return _cgPath == NULL ? NULL : CGPathCreateCopy((CGPathRef)_cgPath);
}

- (signed char)isEmpty
{
    return _cgPath == NULL || CGPathIsEmpty((CGPathRef)_cgPath);
}

- (NSPoint)currentPoint
{
    return _cgPath == NULL ? NSZeroPoint : CGPathGetCurrentPoint((CGPathRef)_cgPath);
}

- (NSRect)bounds
{
    if (_cgPath == NULL) return NSZeroRect;
    // _localPathCache is reserved for element records. Keeping bounds out of
    // that storage avoids aliasing two incompatible cache layouts.
    return CGPathGetPathBoundingBox((CGPathRef)_cgPath);
}

- (NSRect)controlPointBounds
{
    return _cgPath == NULL ? NSZeroRect : CGPathGetBoundingBox((CGPathRef)_cgPath);
}

- (BOOL)containsPoint:(NSPoint)point
{
    if (_cgPath == NULL || !isfinite(point.x) || !isfinite(point.y))
        return NO;
    return CGPathContainsPoint((CGPathRef)_cgPath, NULL, point,
                               self.windingRule == NSEvenOddWindingRule);
}

- (NSBezierPath *)bezierPathByFlatteningPath
{
    NSBezierPath *flattened = [[[self class] alloc] init];
    if (flattened == nil)
        return nil;
    flattened->_lineWidth = _lineWidth;
    flattened->_miterLimit = _miterLimit;
    flattened->_flatness = _flatness;
    flattened->_bpFlags = _bpFlags;
    flattened->_dashedLinePhase = _dashedLinePhase;
    if (_dashedLineCount > 0 && _dashedLinePattern != NULL) {
        if (_dashedLineCount > SIZE_MAX / sizeof(*_dashedLinePattern))
            return nil;
        size_t bytes = (size_t)_dashedLineCount * sizeof(*_dashedLinePattern);
        flattened->_dashedLinePattern = malloc(bytes);
        if (flattened->_dashedLinePattern == NULL)
            return nil;
        memcpy(flattened->_dashedLinePattern, _dashedLinePattern, bytes);
        flattened->_dashedLineCount = _dashedLineCount;
    }

    if (_cgPath != NULL) {
        NSBezierPathFlattenContext context = {
            .path = flattened,
            .current = NSZeroPoint,
            .subpathStart = NSZeroPoint,
            .tolerance = _flatness > 0.0 ? _flatness : 0.1,
        };
        CGPathApply((CGPathRef)_cgPath, &context, NSBezierPathFlattenElement);
    }
    return flattened;
}

- (void)flattenIntoPath:(NSBezierPath *)path
{
    if (path == nil || path == self)
        return;
    NSBezierPath *flattened = [self bezierPathByFlatteningPath];
    if (flattened != nil)
        [path appendBezierPath:flattened];
}

- (long long)elementCount
{
    if (_cgPath == NULL) return 0;
    long long count = 0;
    CGPathApply((CGPathRef)_cgPath, &count,
                (CGPathApplierFunction)NSBezierPathCountElement);
    return count;
}

- (NSBezierPathElement)elementAtIndex:(long long)index
{
    return [self elementAtIndex:index associatedPoints:NULL];
}

- (NSBezierPathElement)elementAtIndex:(long long)index
                       associatedPoints:(NSPoint *)points
{
    if (_cgPath == NULL || index < 0)
        return NSClosePathBezierPathElement;

    size_t count = 0;
    NSBezierPathCachedElement *elements =
        NSBezierPathBuildElementCache((CGPathRef)_cgPath, &count);
    if ((unsigned long long)index >= (unsigned long long)count ||
        elements == NULL) {
        free(elements);
        return NSClosePathBezierPathElement;
    }

    const NSBezierPathCachedElement *element = &elements[index];
    if (points != NULL) {
        NSBezierPathElement type = (NSBezierPathElement)element->type;
        size_t pointCount = type <= NSClosePathBezierPathElement
            ? NSBezierPathPointCount((CGPathElementType)type) : 0;
        for (size_t point = 0; point < pointCount; ++point)
            points[point] = element->points[point];
    }
    NSBezierPathElement result;
    switch ((CGPathElementType)element->type) {
    case kCGPathElementMoveToPoint:
        result = NSMoveToBezierPathElement;
        break;
    case kCGPathElementAddLineToPoint:
        result = NSLineToBezierPathElement;
        break;
    case kCGPathElementAddCurveToPoint:
    case kCGPathElementAddQuadCurveToPoint:
        result = NSCurveToBezierPathElement;
        break;
    case kCGPathElementCloseSubpath:
    default:
        result = NSClosePathBezierPathElement;
        break;
    }
    free(elements);
    return result;
}

- (NSWindingRule)windingRule
{
    return (_bpFlags._flags & 0x08) != 0
        ? NSEvenOddWindingRule : NSNonZeroWindingRule;
}

- (void)setWindingRule:(NSWindingRule)rule
{
    _bpFlags._flags = (_bpFlags._flags & (unsigned char)~0x08) |
        (unsigned char)((rule & 1) << 3);
}

- (double)lineWidth { return _lineWidth; }
- (void)setLineWidth:(double)width { if (isfinite(width) && width >= 0.0) _lineWidth = width; }
- (double)miterLimit { return _miterLimit; }
- (void)setMiterLimit:(double)value { if (isfinite(value) && value >= 0.0) _miterLimit = value; }
- (double)flatness { return _flatness; }
- (void)setFlatness:(double)value { if (isfinite(value) && value >= 0.0) _flatness = value; }
- (NSLineCapStyle)lineCapStyle { return (NSLineCapStyle)((_bpFlags._flags >> 4) & 3); }
- (void)setLineCapStyle:(NSLineCapStyle)value
{
    _bpFlags._flags = (unsigned char)((_bpFlags._flags & 0xcf) |
        (((value <= NSRoundLineCapStyle ? value : NSButtLineCapStyle) & 3) << 4));
}
- (NSLineJoinStyle)lineJoinStyle { return (NSLineJoinStyle)((_bpFlags._flags >> 6) & 3); }
- (void)setLineJoinStyle:(NSLineJoinStyle)value
{
    _bpFlags._flags = (unsigned char)((_bpFlags._flags & 0x3f) |
        (((value <= NSBevelLineJoinStyle ? value : NSMiterLineJoinStyle) & 3) << 6));
}

- (void)getLineDash:(double *)dash count:(long long *)count phase:(double *)phase
{
    if (count != NULL)
        *count = (long long)_dashedLineCount;
    if (phase != NULL)
        *phase = _dashedLinePhase;
    if (dash != NULL && _dashedLinePattern != NULL && _dashedLineCount > 0)
        memcpy(dash, _dashedLinePattern,
               (size_t)_dashedLineCount * sizeof(*_dashedLinePattern));
}

- (void)setLineDash:(const double *)dash count:(long long)count phase:(double)phase
{
    if (dash == NULL) {
        free(_dashedLinePattern);
        _dashedLinePattern = NULL;
        _dashedLineCount = 0;
        _dashedLinePhase = 0.0;
        return;
    }
    if (count < 0 || !isfinite(phase) ||
        (unsigned long long)count > SIZE_MAX / sizeof(*dash))
        return;
    if (count == 0) {
        free(_dashedLinePattern);
        _dashedLinePattern = NULL;
        _dashedLineCount = 0;
        _dashedLinePhase = phase;
        return;
    }

    size_t dashCount = (size_t)count;
    double totalLength = 0.0;
    for (size_t index = 0; index < dashCount; ++index) {
        double length = dash[index];
        if (!isfinite(length) || length < 0.0 ||
            !isfinite(totalLength + length))
            return;
        totalLength += length;
    }
    if (totalLength <= 0.0)
        return;

    double *copy = malloc(dashCount * sizeof(*copy));
    if (copy == NULL)
        return;
    memcpy(copy, dash, dashCount * sizeof(*copy));
    free(_dashedLinePattern);
    _dashedLinePattern = copy;
    _dashedLineCount = (unsigned long long)dashCount;
    _dashedLinePhase = phase;
}

- (void)fill
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context != NULL && _cgPath != NULL && isfinite(_flatness) &&
        _flatness >= 0.0) {
        CGContextSaveGState(context);
        CGContextSetFlatness(context, _flatness);
        CGContextSetBlendMode(context,
                              NSBezierPathBlendMode(graphicsContext.compositingOperation));
        CGPoint phase = graphicsContext.patternPhase;
        CGContextSetPatternPhase(context, CGSizeMake(phase.x, phase.y));
        CGContextAddPath(context, (CGPathRef)_cgPath);
        if (self.windingRule == NSEvenOddWindingRule)
            CGContextEOFillPath(context);
        else
            CGContextFillPath(context);
        CGContextRestoreGState(context);
    }
}

- (void)addClip
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context == NULL || _cgPath == NULL || !isfinite(_flatness) ||
        _flatness < 0.0)
        return;
    CGContextSetFlatness(context, _flatness);
    CGContextBeginPath(context);
    CGContextAddPath(context, (CGPathRef)_cgPath);
    if (self.windingRule == NSEvenOddWindingRule)
        CGContextEOClip(context);
    else
        CGContextClip(context);
    CGContextBeginPath(context);
}

- (void)setClip
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL)
        return;
    CGContextResetClip(context);
    [self addClip];
}

- (void)stroke
{
    NSGraphicsContext *graphicsContext = NSGraphicsContext.currentContext;
    CGContextRef context = graphicsContext.CGContext;
    if (context != NULL && _cgPath != NULL && isfinite(_lineWidth) &&
        _lineWidth >= 0.0 && isfinite(_flatness) && _flatness >= 0.0 &&
        isfinite(_miterLimit) && _miterLimit >= 0.0) {
        CGContextSaveGState(context);
        CGContextSetBlendMode(context,
                              NSBezierPathBlendMode(graphicsContext.compositingOperation));
        CGPoint phase = graphicsContext.patternPhase;
        CGContextSetPatternPhase(context, CGSizeMake(phase.x, phase.y));
        CGContextSetLineWidth(context, _lineWidth);
        CGContextSetFlatness(context, _flatness);
        CGContextSetMiterLimit(context, _miterLimit);
        CGContextSetLineCap(context, (CGLineCap)self.lineCapStyle);
        CGContextSetLineJoin(context, (CGLineJoin)self.lineJoinStyle);
        CGContextSetLineDash(context, _dashedLinePhase, _dashedLinePattern,
                             (size_t)_dashedLineCount);
        CGContextAddPath(context, (CGPathRef)_cgPath);
        CGContextStrokePath(context);
        CGContextRestoreGState(context);
    }
}

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSBezierPath *copy = [[[self class] alloc] init];
    if (copy != nil) {
        if (copy->_cgPath != NULL) CGPathRelease((CGPathRef)copy->_cgPath);
        copy->_cgPath = _cgPath == NULL ? NULL :
            (struct CGPath *)CGPathCreateMutableCopy((CGPathRef)_cgPath);
        copy->_lineWidth = _lineWidth;
        copy->_miterLimit = _miterLimit;
        copy->_flatness = _flatness;
        copy->_bpFlags = _bpFlags;
        if (_dashedLineCount > 0) {
            size_t dashBytes = (size_t)_dashedLineCount * sizeof(*_dashedLinePattern);
            copy->_dashedLinePattern = malloc(dashBytes);
            if (copy->_dashedLinePattern == NULL) {
                return nil;
            }
            memcpy(copy->_dashedLinePattern, _dashedLinePattern, dashBytes);
            copy->_dashedLineCount = _dashedLineCount;
        }
        copy->_dashedLinePhase = _dashedLinePhase;
    }
    return copy;
}
@end
