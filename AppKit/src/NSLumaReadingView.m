// SPDX-License-Identifier: MIT
#import <AppKit/NSLumaReadingView.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>
static char PearsLumaGroupNameKey, PearsLumaWindowServerAwareKey;
@implementation NSLumaReadingView
- (NSString *)groupName { return objc_getAssociatedObject(self, &PearsLumaGroupNameKey); }
- (void)setGroupName:(NSString *)value { objc_setAssociatedObject(self, &PearsLumaGroupNameKey, [value copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (signed char)windowServerAware { return [objc_getAssociatedObject(self, &PearsLumaWindowServerAwareKey) boolValue]; }
- (void)setWindowServerAware:(signed char)value { objc_setAssociatedObject(self, &PearsLumaWindowServerAwareKey, @(value != 0), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (double)_luma { return _luma; }
- (double)luma { return _luma; }
- (void)set_luma:(double)value { _luma = isfinite(value) ? fmax(0.0, fmin(1.0, value)) : 0.0; }
- (void)backdropLayer:(id)layer didChangeLuma:(double)value { (void)layer; self._luma = value; }
// TODO: Provide the window-server backdrop layer used for live luma readings.
- (id)makeBackingLayer { return nil; }
@end
