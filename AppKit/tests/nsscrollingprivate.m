// SPDX-License-Identifier: MIT
#import <AppKit/NS1DVelocityFilter.h>
#import <AppKit/NS2DVelocityFilter.h>

int main(void) {
    @autoreleasepool {
        _NS1DVelocityFilter *one = [_NS1DVelocityFilter new];
        [one addDelta:4.0 withTimestamp:1.0];
        [one addDelta:2.0 withTimestamp:1.1];
        if (![one filteredVelocity]) return 1;
        [one reset];
        if ([one filteredVelocity] != 0.0) return 2;

        _NS2DVelocityFilter *two = [_NS2DVelocityFilter new];
        [two addDelta:CGPointMake(2.0, 3.0) withTimestamp:1.0];
        [two addDelta:CGPointMake(1.0, 1.5) withTimestamp:1.1];
        if (CGPointEqualToPoint([two filteredVelocity], CGPointZero)) return 3;
        [two reset];
        if (!CGPointEqualToPoint([two filteredVelocity], CGPointZero)) return 4;
    }
    return 0;
}
