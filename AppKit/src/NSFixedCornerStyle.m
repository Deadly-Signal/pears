// SPDX-License-Identifier: MIT
#import <AppKit/NSCornerStyle.h>
#import <Foundation/NSNumber.h>
#import <math.h>
@implementation NSFixedCornerStyle
- (instancetype)initWithRadius:(double)value { if ((self = [super init])) self.radius = value; return self; }
- (double)radius { return [self._cornerRadius doubleValue]; }
- (void)setRadius:(double)value { self._cornerRadius = @(isfinite(value) ? fmax(0.0, value) : 0.0); }
- (id)_cornerRadius { return _cornerRadius; }
- (void)set_cornerRadius:(id)value { _cornerRadius = [value copy]; }
- (signed char)_isDependentOnContainerCornerRadii { return 0; }
- (signed char)_isDependentOnOwnGeometry { return 0; }
- (double)_resolvedRadiusForCorner:(unsigned long long)corner subviewRect:(NSRect)rect containerRect:(NSRect)containerRect containerCornerRadius:(double)radius isFlipped:(signed char)flipped {
    (void)corner; (void)rect; (void)containerRect; (void)radius; (void)flipped; return self.radius;
}
- (double)_resolvedRadiusForView:(NSView *)view corner:(unsigned long long)corner { (void)view; (void)corner; return self.radius; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return [[NSFixedCornerStyle alloc] initWithRadius:self.radius]; }
@end
