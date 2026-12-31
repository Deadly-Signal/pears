// SPDX-License-Identifier: MIT
#import <AppKit/NSCornerStyle.h>
#import <AppKit/NSView.h>
#import <Foundation/NSNumber.h>
#import <math.h>
@implementation NSConcentricCornerStyle
- (instancetype)initWithMinimumRadiiStyle:(NSCornerStyle *)style { if ((self = [super init])) _minimumRadiiStyle = [style copy]; _cornerRadius = @0; return self; }
- (id)_cornerRadius { return _cornerRadius; }
- (void)set_cornerRadius:(id)value { _cornerRadius = [value copy]; }
- (NSCornerStyle *)minimumRadiiStyle { return _minimumRadiiStyle; }
- (void)setMinimumRadiiStyle:(NSCornerStyle *)style { _minimumRadiiStyle = [style copy]; }
- (signed char)_isDependentOnContainerCornerRadii { return 1; }
- (signed char)_isDependentOnOwnGeometry { return 1; }
- (double)_resolvedRadiusForCorner:(unsigned long long)corner subviewRect:(NSRect)rect containerRect:(NSRect)containerRect containerCornerRadius:(double)radius isFlipped:(signed char)flipped {
    double left = fmax(0.0, NSMinX(rect) - NSMinX(containerRect));
    double right = fmax(0.0, NSMaxX(containerRect) - NSMaxX(rect));
    double top = flipped ? fmax(0.0, NSMinY(rect) - NSMinY(containerRect)) : fmax(0.0, NSMaxY(containerRect) - NSMaxY(rect));
    double bottom = flipped ? fmax(0.0, NSMaxY(containerRect) - NSMaxY(rect)) : fmax(0.0, NSMinY(rect) - NSMinY(containerRect));
    double inset = corner == 1 ? fmax(left, top) : corner == 2 ? fmax(right, top) : corner == 4 ? fmax(left, bottom) : corner == 8 ? fmax(right, bottom) : 0.0;
    double resolved = fmax(0.0, radius - inset);
    double minimum = [_minimumRadiiStyle _resolvedRadiusForCorner:corner subviewRect:rect containerRect:containerRect containerCornerRadius:radius isFlipped:flipped];
    return fmax(resolved, minimum);
}
- (double)_resolvedRadiusForView:(NSView *)view corner:(unsigned long long)corner {
    NSView *parent = view.superview;
    return [self _resolvedRadiusForCorner:corner subviewRect:view.frame containerRect:parent ? parent.bounds : view.bounds containerCornerRadius:parent ? parent.cornerRadius : 0.0 isFlipped:parent.isFlipped];
}
- (id)copyWithZone:(NSZone *)zone { (void)zone; return [[NSConcentricCornerStyle alloc] initWithMinimumRadiiStyle:_minimumRadiiStyle]; }
@end
