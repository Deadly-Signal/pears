// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollingRubberbandFilter.h>
#import <objc/runtime.h>
static const void *NSRubberbandStateKey = &NSRubberbandStateKey;
@interface NSRubberbandState : NSObject
@property CGPoint delta;
@property CGPoint velocity;
@end
@implementation NSRubberbandState
@end
@implementation _NSScrollingRubberbandFilter
- (void)reset { NSRubberbandState *s = objc_getAssociatedObject(self, NSRubberbandStateKey); s.delta = CGPointZero; s.velocity = CGPointZero; }
- (void)addDelta:(CGPoint)d velocity:(CGPoint)v {
    NSRubberbandState *s = objc_getAssociatedObject(self, NSRubberbandStateKey);
    if (!s) { s = [NSRubberbandState new]; objc_setAssociatedObject(self, NSRubberbandStateKey, s, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
    CGPoint accepted = d;
    if (!self.allowsHorizontalRubberbanding) accepted.x = 0;
    if (!self.allowsVerticalRubberbanding) accepted.y = 0;
    s.delta = accepted; s.velocity = v;
}
- (CGPoint)filteredDelta { return [objc_getAssociatedObject(self, NSRubberbandStateKey) delta]; }
- (CGPoint)filteredVelocity { return [objc_getAssociatedObject(self, NSRubberbandStateKey) velocity]; }
- (signed char)isStretched { CGPoint d = self.filteredDelta; return d.x != 0 || d.y != 0; }
@end
