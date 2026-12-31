// SPDX-License-Identifier: MIT
#import <AppKit/NSCornerStyle.h>
#import <AppKit/NSView.h>
#import <Foundation/NSNumber.h>
#import <math.h>
@implementation NSCapsuleCornerStyle
- (instancetype)init { if ((self = [super init])) _cornerRadius = @0; return self; }
- (id)_cornerRadius { return _cornerRadius; }
- (void)set_cornerRadius:(id)value { _cornerRadius = [value copy]; }
- (signed char)_isDependentOnContainerCornerRadii { return 0; }
- (signed char)_isDependentOnOwnGeometry { return 1; }
- (double)_resolvedRadiusForCorner:(unsigned long long)corner subviewRect:(NSRect)rect containerRect:(NSRect)containerRect containerCornerRadius:(double)radius isFlipped:(signed char)flipped {
    (void)corner; (void)containerRect; (void)radius; (void)flipped;
    double h = isfinite(rect.size.height) ? fmax(0.0, rect.size.height) : 0.0;
    double maximum = [_cornerRadius doubleValue];
    return maximum > 0.0 ? fmin(maximum, h * 0.5) : h * 0.5;
}
- (double)_resolvedRadiusForView:(NSView *)view corner:(unsigned long long)corner {
    return [self _resolvedRadiusForCorner:corner subviewRect:view.bounds containerRect:NSZeroRect containerCornerRadius:0.0 isFlipped:view.isFlipped];
}
- (id)copyWithZone:(NSZone *)zone { (void)zone; NSCapsuleCornerStyle *copy = [[NSCapsuleCornerStyle alloc] init]; copy._cornerRadius = _cornerRadius; return copy; }
@end
