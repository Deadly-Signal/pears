// SPDX-License-Identifier: MIT
#import <AppKit/NS2DVelocityFilter.h>
#import <objc/runtime.h>

static const void *NS2DVelocityStateKey = &NS2DVelocityStateKey;
@interface NS2DVelocityState : NSObject
@property CGPoint velocity;
@property double timestamp;
@end
@implementation NS2DVelocityState
@end

@implementation _NS2DVelocityFilter
- (void)reset {
    NS2DVelocityState *state = objc_getAssociatedObject(self, NS2DVelocityStateKey);
    state.velocity = CGPointZero;
    state.timestamp = 0.0;
}
- (void)addDelta:(CGPoint)delta withTimestamp:(double)timestamp {
    NS2DVelocityState *state = objc_getAssociatedObject(self, NS2DVelocityStateKey);
    if (!state) {
        state = [NS2DVelocityState new];
        objc_setAssociatedObject(self, NS2DVelocityStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    double elapsed = timestamp - state.timestamp;
    if (state.timestamp > 0.0 && elapsed > 0.0 && elapsed < 1.0) {
        CGPoint sample = CGPointMake(delta.x / elapsed, delta.y / elapsed);
        double magnitude = hypot(sample.x, sample.y);
        double limit = self.maxAllowedVelocity;
        if (limit > 0.0 && magnitude > limit) {
            sample.x *= limit / magnitude;
            sample.y *= limit / magnitude;
        }
        state.velocity = state.timestamp == 0.0 ? sample :
            CGPointMake(state.velocity.x * 0.65 + sample.x * 0.35,
                        state.velocity.y * 0.65 + sample.y * 0.35);
    }
    state.timestamp = timestamp;
}
- (signed char)resetIfOutOfDate:(double)timestamp {
    NS2DVelocityState *state = objc_getAssociatedObject(self, NS2DVelocityStateKey);
    if (state.timestamp > 0.0 && timestamp - state.timestamp > 0.25) {
        [self reset];
        return 1;
    }
    return 0;
}
- (double)lastTimestamp { return [objc_getAssociatedObject(self, NS2DVelocityStateKey) timestamp]; }
- (CGPoint)filteredVelocity { return [objc_getAssociatedObject(self, NS2DVelocityStateKey) velocity]; }
@end
