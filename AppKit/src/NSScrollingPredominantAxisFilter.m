// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollingPredominantAxisFilter.h>
#import <objc/runtime.h>
static const void *NSPredominantAxisStateKey = &NSPredominantAxisStateKey;
@interface NSPredominantAxisState : NSObject
@property double timestamp;
@property long long axis;
@end
@implementation NSPredominantAxisState
@end
@implementation _NSScrollingPredominantAxisFilter
- (void)reset { NSPredominantAxisState *s = objc_getAssociatedObject(self, NSPredominantAxisStateKey); s.timestamp = 0; s.axis = 0; }
- (void)filterInputDelta:(CGPoint)d timestamp:(double)t outputDelta:(CGPoint *)o velocity:(CGPoint *)v {
    NSPredominantAxisState *s = objc_getAssociatedObject(self, NSPredominantAxisStateKey);
    if (!s) { s = [NSPredominantAxisState new]; objc_setAssociatedObject(self, NSPredominantAxisStateKey, s, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    if (!s.axis && (fabs(d.x) + fabs(d.y) > 0.0)) s.axis = fabs(d.x) >= fabs(d.y) ? 1 : 2;
    if (o) *o = s.axis == 1 ? CGPointMake(d.x, 0) : (s.axis == 2 ? CGPointMake(0, d.y) : d);
    if (v) *v = CGPointZero;
    s.timestamp = t;
}
- (signed char)resetIfOutOfDate:(double)t { NSPredominantAxisState *s = objc_getAssociatedObject(self, NSPredominantAxisStateKey); if (s.timestamp > 0 && t-s.timestamp > .25) { [self reset]; return 1; } return 0; }
@end
