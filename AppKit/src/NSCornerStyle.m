// SPDX-License-Identifier: MIT
#import <AppKit/NSCornerStyle.h>
#import <AppKit/NSView.h>
@implementation NSCornerStyle
+ (instancetype)capsule { return [[NSCapsuleCornerStyle alloc] init]; }
+ (instancetype)containerConcentric { return [[NSConcentricCornerStyle alloc] initWithMinimumRadiiStyle:nil]; }
+ (instancetype)containerConcentricWithMinimumRadiiStyle:(NSCornerStyle *)style { return [[NSConcentricCornerStyle alloc] initWithMinimumRadiiStyle:style]; }
+ (instancetype)fixedWithRadius:(double)radius { return [[NSFixedCornerStyle alloc] initWithRadius:radius]; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (signed char)_isDependentOnContainerCornerRadii { return 0; }
- (signed char)_isDependentOnOwnGeometry { return 0; }
- (double)_resolvedRadiusForCorner:(unsigned long long)corner subviewRect:(NSRect)rect containerRect:(NSRect)containerRect containerCornerRadius:(double)radius isFlipped:(signed char)flipped {
    (void)corner; (void)rect; (void)containerRect; (void)radius; (void)flipped; return 0.0;
}
- (double)_resolvedRadiusForView:(NSView *)view corner:(unsigned long long)corner { (void)view; (void)corner; return 0.0; }
@end
