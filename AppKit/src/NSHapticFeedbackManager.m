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
    // Haptic output is optional on this platform; keep the performer safe when
    // no service is linked rather than pretending that feedback was delivered.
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
    // No visually timed haptic queue is linked; safely accept and ignore the
    // request instead of reporting a delivery that did not occur.
    (void)performance;
    (void)pattern;
}
@end
