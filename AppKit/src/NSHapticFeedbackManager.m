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
    // TODO: Forward requests to the platform's visually timed haptic queue once
    // that service is part of the runtime link surface.
    (void)performance;
    (void)pattern;
}
@end
