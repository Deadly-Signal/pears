// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

typedef long long NSHapticFeedbackPattern;
typedef unsigned long long NSHapticFeedbackPerformanceTime;

@protocol NSHapticFeedbackPerformer <NSObject>
- (void)performFeedbackPattern:(NSHapticFeedbackPattern)pattern
               performanceTime:(NSHapticFeedbackPerformanceTime)performanceTime;
@end

@interface NSHapticFeedbackManager : NSObject
+ (id<NSHapticFeedbackPerformer>)defaultPerformer;
+ (void)_requestVisuallySynchronizedPerformance:(id)performance
                                 feedbackPattern:(NSHapticFeedbackPattern)pattern;
@end
