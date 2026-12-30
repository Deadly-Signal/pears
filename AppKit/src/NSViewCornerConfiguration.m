// SPDX-License-Identifier: MIT
#import <AppKit/NSViewCornerConfiguration.h>
#import <AppKit/NSView.h>
#import <Foundation/NSGeometry.h>
#import <float.h>
#import <math.h>

@implementation NSViewCornerRadii
- (instancetype)initWithTopLeft:(double)topLeft
                       topRight:(double)topRight
                     bottomLeft:(double)bottomLeft
                    bottomRight:(double)bottomRight
{
    self = [super init];
    if (self) {
        _topLeft = isfinite(topLeft) ? fmax(0.0, topLeft) : 0.0;
        _topRight = isfinite(topRight) ? fmax(0.0, topRight) : 0.0;
        _bottomLeft = isfinite(bottomLeft) ? fmax(0.0, bottomLeft) : 0.0;
        _bottomRight = isfinite(bottomRight) ? fmax(0.0, bottomRight) : 0.0;
    }
    return self;
}
@end

@implementation _NSCornerRadius {
    // Fixed radii store their value; container-concentric radii store the
    // optional minimum and resolve from the view hierarchy at draw time.
    double _fixedValue;
    double _concentricMinimum;
    BOOL _capsule;
}
- (instancetype)initWithRadius:(double)radius
{
    self = [super init];
    if (self) {
        _fixedValue = radius;
        _concentricMinimum = 0.0;
        _capsule = NO;
    }
    return self;
}
+ (instancetype)fixedRadius:(double)radius
{
    return [[self alloc] initWithRadius:radius];
}
+ (instancetype)containerConcentricRadius
{
    return [self containerConcentricRadiusWithMinimum:0.0];
}
+ (instancetype)containerConcentricRadiusWithMinimum:(double)minimum
{
    _NSCornerRadius *radius = [[self alloc] initWithRadius:0.0];
    radius->_concentricMinimum = minimum;
    return radius;
}
- (void)_setCapsuleMaximumRadius:(double)radius
{
    _fixedValue = isfinite(radius) ? fmax(0.0, radius) : DBL_MAX;
    _capsule = YES;
}
- (double)_resolvedRadiusForHeight:(double)height
{
    if (!_capsule)
        return _fixedValue;
    double safeHeight = isfinite(height) ? fmax(0.0, height) : 0.0;
    return fmin(_fixedValue, safeHeight * 0.5);
}
- (BOOL)_isDependentOnOwnGeometry
{
    // Container-concentric radii resolve against the view's own geometry.
    return _capsule || (_concentricMinimum >= 0.0 && _fixedValue == 0.0
        && _concentricMinimum == 0.0);
}
- (BOOL)_isDependentOnContainerCornerRadii { return NO; }
- (double)_resolvedRadiusForCorner:(unsigned long long)corner
                         subviewRect:(NSRect)rect
                        containerRect:(NSRect)containerRect
                containerCornerRadius:(double)containerRadius
                          isFlipped:(BOOL)isFlipped
{
    if (_capsule) {
        double height = isfinite(rect.size.height) ? fmax(0.0, rect.size.height) : 0.0;
        return fmin(_fixedValue, height * 0.5);
    }
    if (_fixedValue != 0.0 || _concentricMinimum < 0.0)
        return _fixedValue;
    double left = fmax(0.0, NSMinX(rect) - NSMinX(containerRect));
    double right = fmax(0.0, NSMaxX(containerRect) - NSMaxX(rect));
    // NSRect coordinates increase upward in an unflipped view and downward
    // in a flipped view. Keep the public corner names stable while selecting
    // the corresponding geometric edge in the container's coordinate space.
    double top = isFlipped
        ? fmax(0.0, NSMinY(rect) - NSMinY(containerRect))
        : fmax(0.0, NSMaxY(containerRect) - NSMaxY(rect));
    double bottom = isFlipped
        ? fmax(0.0, NSMaxY(containerRect) - NSMaxY(rect))
        : fmax(0.0, NSMinY(rect) - NSMinY(containerRect));
    double inset;
    switch (corner) {
    case 1: inset = fmax(left, top); break;
    case 2: inset = fmax(right, top); break;
    case 4: inset = fmax(left, bottom); break;
    case 8: inset = fmax(right, bottom); break;
    default: return 0.0;
    }
    double remaining = isfinite(containerRadius)
        ? fmax(0.0, containerRadius - inset) : 0.0;
    return fmax(_concentricMinimum, remaining);
}
- (double)_resolvedRadiusForView:(NSView *)view
                          corner:(unsigned long long)corner
{
    if (_capsule)
        return [self _resolvedRadiusForHeight:view.bounds.size.height];
    if (_fixedValue != 0.0 || _concentricMinimum < 0.0)
        return _fixedValue;
    NSView *container = view.superview;
    if (container == nil)
        return fmax(0.0, _concentricMinimum);
    NSViewCornerRadii *radii = container._effectiveCornerRadii;
    double parentRadius = 0.0;
    switch (corner) {
    case 1: parentRadius = radii.topLeft; break;
    case 2: parentRadius = radii.topRight; break;
    case 4: parentRadius = radii.bottomLeft; break;
    case 8: parentRadius = radii.bottomRight; break;
    default: return 0.0;
    }
    return [self _resolvedRadiusForCorner:corner subviewRect:view.frame
        containerRect:container.bounds containerCornerRadius:parentRadius
        isFlipped:container.isFlipped];
}
@end

@implementation NSViewCornerConfiguration
+ (instancetype)configurationWithRadius:(_NSCornerRadius *)radius
{
    NSViewCornerConfiguration *configuration =
        [[NSViewCornerConfiguration alloc] init];
    configuration.topLeftRadius = radius;
    configuration.topRightRadius = radius;
    configuration.bottomLeftRadius = radius;
    configuration.bottomRightRadius = radius;
    return configuration;
}
+ (instancetype)configurationWithUniformRadius:(_NSCornerRadius *)radius
{
    return [self configurationWithRadius:radius];
}
+ (instancetype)configurationWithTopLeftRadius:(_NSCornerRadius *)topLeft
                                 topRightRadius:(_NSCornerRadius *)topRight
                              bottomLeftRadius:(_NSCornerRadius *)bottomLeft
                             bottomRightRadius:(_NSCornerRadius *)bottomRight
{
    NSViewCornerConfiguration *configuration =
        [[NSViewCornerConfiguration alloc] init];
    configuration.topLeftRadius = topLeft;
    configuration.topRightRadius = topRight;
    configuration.bottomLeftRadius = bottomLeft;
    configuration.bottomRightRadius = bottomRight;
    return configuration;
}
+ (instancetype)capsuleCornerConfiguration
{
    return [self capsuleCornerConfigurationWithMaximumRadius:DBL_MAX];
}
+ (instancetype)capsuleCornerConfigurationWithMaximumRadius:(double)radius
{
    _NSCornerRadius *capsule = [_NSCornerRadius fixedRadius:radius];
    [capsule _setCapsuleMaximumRadius:radius];
    return [self configurationWithRadius:capsule];
}
- (instancetype)init
{
    self = [super init];
    if (self) {
        _cornerUniformity = 0;
    }
    return self;
}
- (long long)_cornerUniformity { return _cornerUniformity; }
- (BOOL)_isDependentOnOwnGeometry
{
    return [_topLeftRadius _isDependentOnOwnGeometry]
        || [_topRightRadius _isDependentOnOwnGeometry]
        || [_bottomLeftRadius _isDependentOnOwnGeometry]
        || [_bottomRightRadius _isDependentOnOwnGeometry];
}
- (BOOL)_isDependentOnContainerCornerRadii
{
    return [_topLeftRadius _isDependentOnContainerCornerRadii]
        || [_topRightRadius _isDependentOnContainerCornerRadii]
        || [_bottomLeftRadius _isDependentOnContainerCornerRadii]
        || [_bottomRightRadius _isDependentOnContainerCornerRadii];
}
- (NSViewCornerRadii *)_resolvedCornerRadiiForSubviewRect:(NSRect)rect
                                              containerRect:(NSRect)containerRect
                                      containerCornerRadii:(NSViewCornerRadii *)radii
                                                 isFlipped:(BOOL)isFlipped
{
    // Resolve once, then classify the effective radii. Classification is
    // performed after container-derived values are known, since those values
    // can make otherwise different corner sources equal.
    double containerValues[4] = { radii.topLeft, radii.topRight,
                                  radii.bottomLeft, radii.bottomRight };
    _NSCornerRadius *sources[4] = {
        _topLeftRadius, _topRightRadius, _bottomLeftRadius, _bottomRightRadius
    };
    unsigned long long corners[4] = { 1, 2, 4, 8 };
    double values[4];
    for (NSUInteger index = 0; index < 4; index++) {
        values[index] = [sources[index] _resolvedRadiusForCorner:corners[index]
            subviewRect:rect containerRect:containerRect
            containerCornerRadius:containerValues[index] isFlipped:isFlipped];
        // Treat malformed or overflowed intermediate values as no radius.
        // Radius objects normally sanitize fixed inputs, but concentric
        // arithmetic can still overflow when supplied extreme rectangles.
        if (!isfinite(values[index]))
            values[index] = DBL_MAX;
    }
    long long uniformity = _cornerUniformity;
    if (uniformity == 0) {
        BOOL allEqual = values[0] == values[1] && values[0] == values[2]
            && values[0] == values[3];
        BOOL verticalPairs = values[0] == values[2]
            && values[1] == values[3];
        BOOL horizontalPairs = values[0] == values[1]
            && values[2] == values[3];
        if (allEqual)
            uniformity = 1;
        else if (verticalPairs)
            uniformity = 2;
        else if (horizontalPairs)
            uniformity = 3;
    }
    // Tahoe uniformity values encode which edge pairs share a radius; each
    // constrained pair uses the larger radius so neither corner cuts inward.
    switch (uniformity) {
    case 1:
        values[0] = values[1] = values[2] = values[3] =
            fmax(fmax(values[0], values[1]), fmax(values[2], values[3]));
        break;
    case 2:
        values[0] = values[2] = fmax(values[0], values[2]);
        values[1] = values[3] = fmax(values[1], values[3]);
        break;
    case 3:
        values[0] = values[1] = fmax(values[0], values[1]);
        values[2] = values[3] = fmax(values[2], values[3]);
        break;
    case 4:
        values[0] = values[2] = fmax(values[0], values[2]);
        break;
    case 5:
        values[0] = values[1] = fmax(values[0], values[1]);
        break;
    case 6:
        values[1] = values[3] = fmax(values[1], values[3]);
        break;
    case 7:
        values[2] = values[3] = fmax(values[2], values[3]);
        break;
    default:
        break;
    }
    double width = isfinite(rect.size.width) ? fmax(0.0, rect.size.width) : 0.0;
    double height = isfinite(rect.size.height) ? fmax(0.0, rect.size.height) : 0.0;
    // A radius larger than the available geometry cannot affect the result
    // beyond that geometry. Capping first also keeps pair sums finite.
    for (NSUInteger index = 0; index < 4; index++)
        values[index] = fmin(values[index], fmax(width, height));
    double scale = 1.0;
    double sum = values[0] + values[1];
    if (sum > width && sum > 0.0)
        scale = fmin(scale, width / sum);
    sum = values[2] + values[3];
    if (sum > width && sum > 0.0)
        scale = fmin(scale, width / sum);
    sum = values[0] + values[2];
    if (sum > height && sum > 0.0)
        scale = fmin(scale, height / sum);
    sum = values[1] + values[3];
    if (sum > height && sum > 0.0)
        scale = fmin(scale, height / sum);
    return [[NSViewCornerRadii alloc] initWithTopLeft:values[0] * scale
                                             topRight:values[1] * scale
                                           bottomLeft:values[2] * scale
                                          bottomRight:values[3] * scale];
}
- (_NSCornerRadius *)topLeftRadius { return _topLeftRadius; }
- (void)setTopLeftRadius:(_NSCornerRadius *)radius
{
    if (_topLeftRadius == radius)
        return;
    _topLeftRadius = radius;
    _cornerUniformity = 0;
}
- (_NSCornerRadius *)topRightRadius { return _topRightRadius; }
- (void)setTopRightRadius:(_NSCornerRadius *)radius
{
    if (_topRightRadius == radius)
        return;
    _topRightRadius = radius;
    _cornerUniformity = 0;
}
- (_NSCornerRadius *)bottomLeftRadius { return _bottomLeftRadius; }
- (void)setBottomLeftRadius:(_NSCornerRadius *)radius
{
    if (_bottomLeftRadius == radius)
        return;
    _bottomLeftRadius = radius;
    _cornerUniformity = 0;
}
- (_NSCornerRadius *)bottomRightRadius { return _bottomRightRadius; }
- (void)setBottomRightRadius:(_NSCornerRadius *)radius
{
    if (_bottomRightRadius == radius)
        return;
    _bottomRightRadius = radius;
    _cornerUniformity = 0;
}
@end
