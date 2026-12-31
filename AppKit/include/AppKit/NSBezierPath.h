// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSGeometry.h>
#import <CoreGraphics/CGPath.h>

@class NSAffineTransform;

typedef NSUInteger NSBezierPathElement;
enum {
    NSMoveToBezierPathElement = 0,
    NSLineToBezierPathElement = 1,
    NSCurveToBezierPathElement = 2,
    NSClosePathBezierPathElement = 3,
};

typedef NSUInteger NSWindingRule;
enum {
    NSNonZeroWindingRule = 0,
    NSEvenOddWindingRule = 1,
};

typedef NSUInteger NSLineCapStyle;
enum { NSButtLineCapStyle = 0, NSSquareLineCapStyle = 1, NSRoundLineCapStyle = 2 };
typedef NSUInteger NSLineJoinStyle;
enum { NSMiterLineJoinStyle = 0, NSRoundLineJoinStyle = 1, NSBevelLineJoinStyle = 2 };

@interface NSBezierPath : NSObject <NSCopying, NSSecureCoding> {
@private
    double _lineWidth;
    double _miterLimit;
    double _flatness;
    double *_dashedLinePattern;
    unsigned long long _dashedLineCount;
    double _dashedLinePhase;
    struct CGPath *_cgPath;
    struct {
        unsigned long long count;
        CGPoint currentPoint;
        CGPoint subpathPoint;
        CGPoint reserved;
    } *_localPathCache;
    struct { unsigned int _flags:8; unsigned int _pathState:2; unsigned int _unused:22; } _bpFlags;
}
+ (instancetype)bezierPath;
+ (instancetype)bezierPathWithRect:(NSRect)rect;
+ (instancetype)bezierPathWithCGPath:(CGPathRef)path;
+ (BOOL)supportsSecureCoding;
- (instancetype)init;
- (instancetype)initWithCoder:(NSCoder *)coder;
- (void)encodeWithCoder:(NSCoder *)coder;
- (void)moveToPoint:(NSPoint)point;
- (void)lineToPoint:(NSPoint)point;
- (void)curveToPoint:(NSPoint)point controlPoint1:(NSPoint)point1
       controlPoint2:(NSPoint)point2;
- (void)appendBezierPathWithArcWithCenter:(NSPoint)center radius:(CGFloat)radius
                               startAngle:(CGFloat)startAngle
                                 endAngle:(CGFloat)endAngle
                                clockwise:(BOOL)clockwise;
- (void)appendBezierPathWithArcFromPoint:(NSPoint)point1
                                 toPoint:(NSPoint)point2
                                  radius:(CGFloat)radius;
- (void)closePath;
- (BOOL)containsPoint:(NSPoint)point;
- (NSBezierPathElement)elementAtIndex:(long long)index;
- (NSBezierPathElement)elementAtIndex:(long long)index
                      associatedPoints:(NSPoint *)points;
- (void)appendBezierPathWithRect:(NSRect)rect;
- (void)appendBezierPath:(NSBezierPath *)path;
- (void)appendBezierPathWithCGPath:(CGPathRef)path;
- (void)appendBezierPathWithOvalInRect:(NSRect)rect;
- (void)appendBezierPathWithPoints:(const NSPoint *)points count:(long long)count;
- (void)transformUsingAffineTransform:(NSAffineTransform *)transform;
- (void)setCGPath:(CGPathRef)path;
- (void)flattenIntoPath:(NSBezierPath *)path;
- (NSBezierPath *)bezierPathByReversingPath;
- (void)removeAllPoints;
@property (readonly) CGPathRef CGPath;
@property (readonly, getter=isEmpty) signed char empty;
@property (readonly) NSPoint currentPoint;
@property (readonly) NSRect bounds;
@property (readonly) NSRect controlPointBounds;
@property (readonly) long long elementCount;
@property (readonly, copy) NSBezierPath *bezierPathByFlatteningPath;
@property double lineWidth;
@property double miterLimit;
@property double flatness;
@property NSLineCapStyle lineCapStyle;
@property NSLineJoinStyle lineJoinStyle;
- (void)getLineDash:(double *)dash count:(long long *)count phase:(double *)phase;
- (void)setLineDash:(const double *)dash count:(long long)count phase:(double)phase;
- (void)fill;
- (void)stroke;
- (void)addClip;
- (void)setClip;
@property NSWindingRule windingRule;
@end
