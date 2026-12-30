// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSObject.h>

// _NSCornerRadius models one corner's radius source: a fixed value or a
// container-concentric resolution. Tahoe exposes it as a private helper.
@interface _NSCornerRadius : NSObject
+ (instancetype)fixedRadius:(double)radius;
+ (instancetype)containerConcentricRadius;
+ (instancetype)containerConcentricRadiusWithMinimum:(double)minimum;
- (instancetype)initWithRadius:(double)radius;
@property (nonatomic, readonly) BOOL _isDependentOnOwnGeometry;
@property (nonatomic, readonly) BOOL _isDependentOnContainerCornerRadii;
- (double)_resolvedRadiusForView:(NSView *)view
                          corner:(unsigned long long)corner;
- (double)_resolvedRadiusForCorner:(unsigned long long)corner
                         subviewRect:(NSRect)rect
                        containerRect:(NSRect)containerRect
                containerCornerRadius:(double)containerRadius
                          isFlipped:(BOOL)isFlipped;
- (double)_resolvedRadiusForHeight:(double)height;
- (void)_setCapsuleMaximumRadius:(double)radius;
@end

// Resolved corner radii are ordered top-left, top-right, bottom-left,
// bottom-right. This value object is used by the geometry resolver.
@interface NSViewCornerRadii : NSObject
@property (nonatomic, readonly) double topLeft;
@property (nonatomic, readonly) double topRight;
@property (nonatomic, readonly) double bottomLeft;
@property (nonatomic, readonly) double bottomRight;
- (instancetype)initWithTopLeft:(double)topLeft
                       topRight:(double)topRight
                     bottomLeft:(double)bottomLeft
                    bottomRight:(double)bottomRight;
@end

// NSViewCornerConfiguration is a macOS 26 AppKit class describing per-corner
// radii for a view. This clean-room reimplementation preserves the Tahoe
// ivar order and offsets (0x8 through 0x48).
@interface NSViewCornerConfiguration : NSObject {
@private
    id _topLeft;           // 0x8
    id _topRight;          // 0x10
    id _bottomLeft;        // 0x18
    id _bottomRight;       // 0x20
    _NSCornerRadius *_topLeftRadius;    // 0x28
    _NSCornerRadius *_topRightRadius;   // 0x30
    _NSCornerRadius *_bottomLeftRadius; // 0x38
    _NSCornerRadius *_bottomRightRadius; // 0x40
    long long _cornerUniformity;         // 0x48
}
+ (instancetype)configurationWithRadius:(_NSCornerRadius *)radius;
+ (instancetype)configurationWithUniformRadius:(_NSCornerRadius *)radius;
+ (instancetype)configurationWithTopLeftRadius:(_NSCornerRadius *)topLeft
                                 topRightRadius:(_NSCornerRadius *)topRight
                              bottomLeftRadius:(_NSCornerRadius *)bottomLeft
                             bottomRightRadius:(_NSCornerRadius *)bottomRight;
+ (instancetype)capsuleCornerConfiguration;
+ (instancetype)capsuleCornerConfigurationWithMaximumRadius:(double)radius;
@property (nonatomic, copy) _NSCornerRadius *topLeftRadius;
@property (nonatomic, copy) _NSCornerRadius *topRightRadius;
@property (nonatomic, copy) _NSCornerRadius *bottomLeftRadius;
@property (nonatomic, copy) _NSCornerRadius *bottomRightRadius;
@property (nonatomic, readonly) long long _cornerUniformity;
@property (nonatomic, readonly) BOOL _isDependentOnOwnGeometry;
@property (nonatomic, readonly) BOOL _isDependentOnContainerCornerRadii;
- (NSViewCornerRadii *)_resolvedCornerRadiiForSubviewRect:(NSRect)rect
                                              containerRect:(NSRect)containerRect
                                      containerCornerRadii:(NSViewCornerRadii *)radii
                                                 isFlipped:(BOOL)isFlipped;
@end
