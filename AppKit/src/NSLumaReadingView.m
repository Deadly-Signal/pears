// SPDX-License-Identifier: MIT
#import <AppKit/NSLumaReadingView.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>
static char PearsLumaGroupNameKey, PearsLumaWindowServerAwareKey;
@implementation NSLumaReadingView
- (NSString *)groupName { return objc_getAssociatedObject(self, &PearsLumaGroupNameKey); }
- (void)setGroupName:(NSString *)value { objc_setAssociatedObject(self, &PearsLumaGroupNameKey, [value isKindOfClass:[NSString class]] ? [value copy] : nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (signed char)windowServerAware { return [objc_getAssociatedObject(self, &PearsLumaWindowServerAwareKey) boolValue]; }
- (void)setWindowServerAware:(signed char)value { objc_setAssociatedObject(self, &PearsLumaWindowServerAwareKey, @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (double)_luma { return _luma; }
- (double)luma { return _luma; }
- (void)set_luma:(double)value
{
    if (!isfinite(value))
        return;
    double newLuma = fmax(0.0, fmin(1.0, value));
    if (_luma == newLuma)
        return;
    _luma = newLuma;
    [self setNeedsDisplay:YES];
}
- (void)backdropLayer:(id)layer didChangeLuma:(double)value { (void)layer; self._luma = value; }
// TODO: Supply a backdrop layer when WindowServer exports live luma readings.
- (id)makeBackingLayer { return nil; }
@end
