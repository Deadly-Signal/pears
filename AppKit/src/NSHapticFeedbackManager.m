// SPDX-License-Identifier: MIT
#import <AppKit/NSHapticFeedbackManager.h>
#import <Foundation/NSNumber.h>
#import <dispatch/dispatch.h>

@interface _NSNullHapticFeedbackPerformer : NSObject <NSHapticFeedbackPerformer>
@end

@implementation _NSNullHapticFeedbackPerformer
- (void)performFeedbackPattern:(NSHapticFeedbackPattern)pattern
               performanceTime:(NSHapticFeedbackPerformanceTime)performanceTime
{
    // TODO: Route feedback through the platform haptic service when available.
    (void)pattern;
    (void)performanceTime;
}
@end

@implementation NSHapticFeedbackManager
+ (id<NSHapticFeedbackPerformer>)defaultPerformer
{
    static id<NSHapticFeedbackPerformer> performer;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        performer = [[_NSNullHapticFeedbackPerformer alloc] init];
    });
    return performer;
}
+ (void)_requestVisuallySynchronizedPerformance:(id)performance
                                 feedbackPattern:(NSHapticFeedbackPattern)pattern
{
    // TODO: Synchronize with the platform's visually timed performance queue.
    (void)performance;
    (void)pattern;
}
@end
