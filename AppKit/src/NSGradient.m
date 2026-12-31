// SPDX-License-Identifier: MIT
#import <AppKit/NSGradient.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSSet.h>
#import <CoreGraphics/CGColor.h>
#import <CoreGraphics/CGContext.h>
#import <CoreGraphics/CGGradient.h>
#import <objc/runtime.h>
#include <stdlib.h>
#include <math.h>
#include <stdarg.h>

static char NSGradientCGGradientKey;

@interface NSGradient (StorageAccess)
- (NSArray *)_gradientColors;
- (NSArray *)_gradientLocations;
- (NSColorSpace *)_gradientColorSpace;
@end

@interface NSGradientStorage : NSObject {
@public
    CGGradientRef gradient;
}
@end

@implementation NSGradientStorage
- (void)dealloc
{
    if (gradient != NULL) CGGradientRelease(gradient);
}
@end

static BOOL NSGradientFinitePoint(NSPoint point)
{
    return isfinite(point.x) && isfinite(point.y);
}

static CGGradientRef NSGradientCreateCGGradient(NSGradient *gradient)
{
    NSArray *colors = [gradient _gradientColors];
    NSArray *locations = [gradient _gradientLocations];
    NSColorSpace *space = [gradient _gradientColorSpace];
    if (colors.count < 2 || colors.count != locations.count ||
        space.CGColorSpace == NULL)
        return NULL;

    size_t count = colors.count;
    size_t componentCount =
        CGColorSpaceGetNumberOfComponents(space.CGColorSpace) + 1;
    CGFloat *components = calloc(count * componentCount, sizeof(CGFloat));
    CGFloat *positions = calloc(count, sizeof(CGFloat));
    if (components == NULL || positions == NULL) {
        free(components);
        free(positions);
        return NULL;
    }
    BOOL valid = YES;
    for (NSUInteger index = 0; index < count; index++) {
        NSColor *color = [colors[index] colorUsingColorSpace:space];
        NSNumber *number = locations[index];
        double location = number.doubleValue;
        if (color == nil || !isfinite(location)) {
            valid = NO;
            break;
        }
        color = [color colorUsingColorSpace:space];
        if (color == nil || color.numberOfComponents != (long)componentCount) {
            valid = NO;
            break;
        }
        positions[index] = (CGFloat)location;
        [color getComponents:components + index * componentCount];
        for (size_t component = 0; component < componentCount; component++) {
            if (!isfinite(components[index * componentCount + component]))
                valid = NO;
        }
    }
    CGGradientRef result = NULL;
    if (valid) {
        result = CGGradientCreateWithColorComponents(space.CGColorSpace,
            components, positions, count);
    }
    free(components);
    free(positions);
    return result;
}

@implementation NSGradient

+ (BOOL)supportsSecureCoding { return YES; }

- (instancetype)init
{
    return [self initWithColors:@[[NSColor blackColor], [NSColor whiteColor]]];
}

- (instancetype)initWithStartingColor:(NSColor *)startingColor
                           endingColor:(NSColor *)endingColor
{
    if (startingColor == nil || endingColor == nil) return nil;
    return [self initWithColors:@[startingColor, endingColor]];
}

- (instancetype)initWithColors:(NSArray *)colors
{
    if (colors == nil || colors.count < 2) return nil;
    return [self initWithColors:colors atLocations:NULL
                      colorSpace:[NSColorSpace genericRGBColorSpace]];
}

- (instancetype)initWithColorsAndLocations:(NSColor *)firstColor, ...
{
    if (firstColor == nil) return nil;
    NSMutableArray *colors = [NSMutableArray array];
    NSMutableArray *locations = [NSMutableArray array];
    va_list arguments;
    va_start(arguments, firstColor);
    NSColor *color = firstColor;
    while (color != nil) {
        double location = va_arg(arguments, double);
        if (!isfinite(location) || location < 0.0 || location > 1.0) {
            va_end(arguments);
            return nil;
        }
        [colors addObject:color];
        [locations addObject:@(location)];
        color = va_arg(arguments, NSColor *);
    }
    va_end(arguments);
    if (colors.count < 2) return nil;
    self = [super init];
    if (self != nil) {
        _colors = [colors copy];
        _locations = [locations copy];
        _colorSpace = [NSColorSpace genericRGBColorSpace];
    }
    return self;
}

- (instancetype)initWithColors:(NSArray *)colors
                   atLocations:(const CGFloat *)locations
                     colorSpace:(NSColorSpace *)colorSpace
{
    if (colors == nil || colors.count < 2) return nil;
    NSMutableArray *validatedLocations = [NSMutableArray arrayWithCapacity:colors.count];
    double previous = -1.0;
    for (NSUInteger index = 0; index < colors.count; index++) {
        if (![colors[index] isKindOfClass:[NSColor class]]) return nil;
        double location = locations != NULL ? locations[index] :
            (double)index / (double)(colors.count - 1);
        if (!isfinite(location) || location < 0.0 || location > 1.0 ||
            location < previous)
            return nil;
        [validatedLocations addObject:@(location)];
        previous = location;
    }
    self = [super init];
    if (self != nil) {
        _colors = [colors copy];
        _locations = [validatedLocations copy];
        _colorSpace = colorSpace ?: [NSColorSpace genericRGBColorSpace];
    }
    return self;
}

- (NSColorSpace *)colorSpace { return _colorSpace; }
- (NSArray *)_gradientColors { return _colors; }
- (NSArray *)_gradientLocations { return _locations; }
- (NSColorSpace *)_gradientColorSpace { return _colorSpace; }
- (long long)numberOfColorStops { return (long long)_colors.count; }

- (void)getColor:(NSColor **)color location:(CGFloat *)location atIndex:(long long)index
{
    if (index < 0 || (NSUInteger)index >= _colors.count) {
        if (color != NULL) *color = nil;
        if (location != NULL) *location = NAN;
        return;
    }
    if (color != NULL) *color = _colors[(NSUInteger)index];
    if (location != NULL) *location = [_locations[(NSUInteger)index] doubleValue];
}

- (NSColor *)interpolatedColorAtLocation:(CGFloat)location
{
    if (!isfinite(location) || _colors.count == 0) return nil;
    if (location <= [_locations[0] doubleValue]) return _colors[0];
    NSUInteger last = _colors.count - 1;
    if (location >= [_locations[last] doubleValue]) return _colors[last];
    for (NSUInteger index = 1; index < _colors.count; index++) {
        double end = [_locations[index] doubleValue];
        if (location <= end) {
            double start = [_locations[index - 1] doubleValue];
            double fraction = end > start ? (location - start) / (end - start) : 1.0;
            NSColor *left = [_colors[index - 1] colorUsingColorSpace:_colorSpace];
            NSColor *right = [_colors[index] colorUsingColorSpace:_colorSpace];
            if (left == nil || right == nil) return nil;
            return [left blendedColorWithFraction:fraction ofColor:right];
        }
    }
    return _colors[last];
}

- (struct CGGradient *)CGGradient
{
    NSGradientStorage *storage =
        objc_getAssociatedObject(self, &NSGradientCGGradientKey);
    if (storage == nil) {
        CGGradientRef gradient = NSGradientCreateCGGradient(self);
        if (gradient == NULL) return NULL;
        storage = [NSGradientStorage new];
        storage->gradient = gradient;
        objc_setAssociatedObject(self, &NSGradientCGGradientKey, storage,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return storage->gradient;
}

- (void)drawFromPoint:(NSPoint)startPoint toPoint:(NSPoint)endPoint
              options:(NSUInteger)options
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    CGGradientRef gradient = self.CGGradient;
    if (context == NULL || gradient == NULL || !NSGradientFinitePoint(startPoint) ||
        !NSGradientFinitePoint(endPoint) ||
        (startPoint.x == endPoint.x && startPoint.y == endPoint.y))
        return;
    CGContextDrawLinearGradient(context, gradient, startPoint, endPoint,
                                (CGGradientDrawingOptions)options);
}

- (void)drawFromCenter:(NSPoint)startCenter radius:(CGFloat)startRadius
              toCenter:(NSPoint)endCenter radius:(CGFloat)endRadius
               options:(NSUInteger)options
{
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    CGGradientRef gradient = self.CGGradient;
    if (context == NULL || gradient == NULL ||
        !NSGradientFinitePoint(startCenter) || !NSGradientFinitePoint(endCenter) ||
        !isfinite(startRadius) || !isfinite(endRadius) ||
        startRadius < 0.0 || endRadius < 0.0)
        return;
    CGContextDrawRadialGradient(context, gradient, startCenter, startRadius,
                                endCenter, endRadius,
                                (CGGradientDrawingOptions)options);
}

- (void)drawInRect:(NSRect)rect angle:(CGFloat)angle
{
    if (!isfinite(angle) || !NSGradientFinitePoint(rect.origin) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0)
        return;
    double radians = angle * (M_PI / 180.0);
    NSPoint center = NSMakePoint(NSMidX(rect), NSMidY(rect));
    double extent = fabs(cos(radians)) * rect.size.width +
                    fabs(sin(radians)) * rect.size.height;
    NSPoint delta = NSMakePoint(cos(radians) * extent / 2.0,
                                sin(radians) * extent / 2.0);
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL) return;
    CGContextSaveGState(context);
    CGContextClipToRect(context, rect);
    [self drawFromPoint:NSMakePoint(center.x - delta.x, center.y - delta.y)
                toPoint:NSMakePoint(center.x + delta.x, center.y + delta.y)
                options:kCGGradientDrawsBeforeStartLocation |
                        kCGGradientDrawsAfterEndLocation];
    CGContextRestoreGState(context);
}

- (void)drawInRect:(NSRect)rect relativeCenterPosition:(NSPoint)position
{
    if (!NSGradientFinitePoint(position) || !NSGradientFinitePoint(rect.origin) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0)
        return;
    NSPoint center = NSMakePoint(rect.origin.x + position.x * rect.size.width,
                                 rect.origin.y + position.y * rect.size.height);
    double radius = hypot(rect.size.width, rect.size.height);
    [self drawFromCenter:center radius:0.0 toCenter:center radius:radius
                 options:kCGGradientDrawsBeforeStartLocation |
                         kCGGradientDrawsAfterEndLocation];
}

- (void)drawInBezierPath:(NSBezierPath *)path angle:(CGFloat)angle
{
    if (path == nil || !isfinite(angle)) return;
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL) return;
    CGContextSaveGState(context);
    CGContextAddPath(context, path.CGPath);
    CGContextClip(context);
    [self drawInRect:path.bounds angle:angle];
    CGContextRestoreGState(context);
}

- (void)drawInBezierPath:(NSBezierPath *)path relativeCenterPosition:(NSPoint)position
{
    if (path == nil) return;
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    if (context == NULL) return;
    CGContextSaveGState(context);
    CGContextAddPath(context, path.CGPath);
    CGContextClip(context);
    [self drawInRect:path.bounds relativeCenterPosition:position];
    CGContextRestoreGState(context);
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    NSSet *allowed = [NSSet setWithObjects:[NSArray class], [NSColor class],
                      [NSColorSpace class], [NSNumber class], nil];
    NSArray *colors = [coder decodeObjectOfClasses:allowed forKey:@"colors"];
    NSArray *locations = [coder decodeObjectOfClasses:allowed forKey:@"locations"];
    NSColorSpace *space = [coder decodeObjectOfClass:[NSColorSpace class]
                                               forKey:@"colorSpace"];
    if (colors.count < 2 || locations.count != colors.count) return nil;
    CGFloat *values = calloc(locations.count, sizeof(CGFloat));
    if (values == NULL) return nil;
    for (NSUInteger index = 0; index < locations.count; index++)
        values[index] = [locations[index] doubleValue];
    self = [self initWithColors:colors atLocations:values colorSpace:space];
    free(values);
    return self;
}

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_colors forKey:@"colors"];
    [coder encodeObject:_locations forKey:@"locations"];
    [coder encodeObject:_colorSpace forKey:@"colorSpace"];
}

- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return self;
}

@end
