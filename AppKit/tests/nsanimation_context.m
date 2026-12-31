// SPDX-License-Identifier: MIT
#import <AppKit/NSAnimation.h>
#include <assert.h>

int main(void)
{
    __block BOOL changed = NO;
    __block BOOL completed = NO;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        assert([NSAnimationContext currentContext] == context);
        context.duration = 0.4;
        context.allowsImplicitAnimation = YES;
        changed = YES;
    } completionHandler:^{
        completed = YES;
    }];
    assert(changed);
    /* Completion is queued on the main queue after the synchronous group. */
    assert(!completed);
    return 0;
}
