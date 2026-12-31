// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@class NSView, NSCornerStyle;
@interface NSCornerStyle : NSObject <NSCopying>
+ (instancetype)capsule;
+ (instancetype)containerConcentric;
+ (instancetype)containerConcentricWithMinimumRadiiStyle:(NSCornerStyle *)style;
+ (instancetype)fixedWithRadius:(double)radius;
- (signed char)_isDependentOnContainerCornerRadii;
- (signed char)_isDependentOnOwnGeometry;
- (double)_resolvedRadiusForCorner:(unsigned long long)corner subviewRect:(NSRect)rect containerRect:(NSRect)containerRect containerCornerRadius:(double)radius isFlipped:(signed char)flipped;
- (double)_resolvedRadiusForView:(NSView *)view corner:(unsigned long long)corner;
@end
@interface NSFixedCornerStyle : NSCornerStyle {
@private id _cornerRadius;
}
@property (copy) id _cornerRadius;
@property double radius;
- (instancetype)initWithRadius:(double)radius;
@end
@interface NSCapsuleCornerStyle : NSCornerStyle {
@private id _cornerRadius;
}
@property (copy) id _cornerRadius;
@end
@interface NSConcentricCornerStyle : NSCornerStyle {
@private id _cornerRadius;
@private NSCornerStyle *_minimumRadiiStyle;
}
@property (copy) id _cornerRadius;
@property (copy) NSCornerStyle *minimumRadiiStyle;
- (instancetype)initWithMinimumRadiiStyle:(NSCornerStyle *)style;
@end
