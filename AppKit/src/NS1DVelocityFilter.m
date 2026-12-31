// SPDX-License-Identifier: MIT
#import <AppKit/NS1DVelocityFilter.h>
#import <objc/runtime.h>
#import <math.h>

static const void *NS1DVelocityStateKey = &NS1DVelocityStateKey;
@interface NS1DVelocityState : NSObject
@property double velocity;
@end
@implementation NS1DVelocityState
@end

@implementation _NS1DVelocityFilter
- (void)reset {
    self.lastTimestamp = 0.0;
    NS1DVelocityState *state = objc_getAssociatedObject(self, NS1DVelocityStateKey);
    state.velocity = 0.0;
}
- (void)addDelta:(double)delta withTimestamp:(double)timestamp {
    NS1DVelocityState *state = objc_getAssociatedObject(self, NS1DVelocityStateKey);
    if (!state) {
        state = [NS1DVelocityState new];
        objc_setAssociatedObject(self, NS1DVelocityStateKey, state, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    double elapsed = timestamp - self.lastTimestamp;
    if (self.lastTimestamp > 0.0 && elapsed > 0.0 && elapsed < 1.0) {
        double sample = delta / elapsed;
        double limit = self.maxAllowedVelocity;
        if (limit > 0.0) sample = fmax(-limit, fmin(limit, sample));
        state.velocity = state.velocity == 0.0 ? sample : state.velocity * 0.65 + sample * 0.35;
    }
    self.lastTimestamp = timestamp;
}
- (signed char)resetIfOutOfDate:(double)timestamp {
    if (self.lastTimestamp > 0.0 && timestamp - self.lastTimestamp > 0.25) {
        [self reset];
        return 1;
    }
    return 0;
}
- (double)filteredVelocity {
    return [objc_getAssociatedObject(self, NS1DVelocityStateKey) velocity];
}
@end
