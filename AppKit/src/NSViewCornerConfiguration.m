// SPDX-License-Identifier: MIT
#import <AppKit/NSViewCornerConfiguration.h>
#import <AppKit/NSView.h>
#import <Foundation/NSGeometry.h>

@implementation _NSCornerRadius {
    // Fixed radii store their value; container-concentric radii store the
    // optional minimum and resolve from the view hierarchy at draw time.
    double _fixedValue;
    double _concentricMinimum;
}
- (instancetype)initWithRadius:(double)radius
{
    self = [super init];
    if (self) {
        _fixedValue = radius;
        _concentricMinimum = 0.0;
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
- (BOOL)_isDependentOnOwnGeometry
{
    // Container-concentric radii resolve against the view's own geometry.
    return _concentricMinimum >= 0.0 && _fixedValue == 0.0
        && _concentricMinimum == 0.0;
}
- (BOOL)_isDependentOnContainerCornerRadii { return NO; }
- (double)_resolvedRadiusForView:(NSView *)view
                          corner:(unsigned long long)corner
{
    // Fixed radii resolve directly; concentric resolution needs the
    // enclosing container's geometry, which the local surface reports as
    // the fixed value.
    // TODO: Intersect with the enclosing container's concentric radii once
    // the container corner surface is wired into NSView.
    (void)view;
    (void)corner;
    return _fixedValue;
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
    // TODO: Derive the capsule radius from the view's bounds height once
    // the geometry hook is available to class factories.
    return [self configurationWithRadius:[_NSCornerRadius fixedRadius:0.0]];
}
+ (instancetype)capsuleCornerConfigurationWithMaximumRadius:(double)radius
{
    return [self configurationWithRadius:[_NSCornerRadius fixedRadius:radius]];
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
- (_NSCornerRadius *)topLeftRadius { return _topLeftRadius; }
- (void)setTopLeftRadius:(_NSCornerRadius *)radius
{
    if (_topLeftRadius == radius)
        return;
    _topLeftRadius = radius;
    // TODO: Reuniformity classification and redraw invalidation.
}
- (_NSCornerRadius *)topRightRadius { return _topRightRadius; }
- (void)setTopRightRadius:(_NSCornerRadius *)radius
{
    if (_topRightRadius == radius)
        return;
    _topRightRadius = radius;
}
- (_NSCornerRadius *)bottomLeftRadius { return _bottomLeftRadius; }
- (void)setBottomLeftRadius:(_NSCornerRadius *)radius
{
    if (_bottomLeftRadius == radius)
        return;
    _bottomLeftRadius = radius;
}
- (_NSCornerRadius *)bottomRightRadius { return _bottomRightRadius; }
- (void)setBottomRightRadius:(_NSCornerRadius *)radius
{
    if (_bottomRightRadius == radius)
        return;
    _bottomRightRadius = radius;
}
@end
