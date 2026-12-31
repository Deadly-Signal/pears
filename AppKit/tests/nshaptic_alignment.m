// SPDX-License-Identifier: MIT
#import <AppKit/NSAlignmentFeedbackFilter.h>
#import <AppKit/NSHapticFeedbackManager.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>

int main(void)
{
    id<NSHapticFeedbackPerformer> performer = [NSHapticFeedbackManager defaultPerformer];
    if (performer == nil || ![performer respondsToSelector:
            @selector(performFeedbackPattern:performanceTime:)])
        return 1;
    [performer performFeedbackPattern:0 performanceTime:0];

    NSAlignmentFeedbackFilter *filter = [[NSAlignmentFeedbackFilter alloc] init];
    id<NSAlignmentFeedbackToken> token =
        [filter alignmentFeedbackTokenForMovementInView:nil
            previousPoint:NSMakePoint(0.0, 0.0)
            alignedPoint:NSMakePoint(10.0, 20.0)
            defaultPoint:NSMakePoint(0.0, 0.0)];
    if (token == nil)
        return 2;
    [filter performFeedback:token performanceTime:0];
    return [filter alignmentFeedbackTokenForHorizontalMovementInView:nil
        previousX:0.0 alignedX:0.0 defaultX:0.0] == nil;
}
