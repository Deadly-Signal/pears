// SPDX-License-Identifier: MIT
#import <AppKit/NSInputFeedbackManager.h>
#import <dispatch/dispatch.h>

@interface _NSInputFeedbackNullPerformer : NSObject
@end

@implementation _NSInputFeedbackNullPerformer
@end

@implementation NSInputFeedbackManager
+ (id)defaultPerformer
{
    static id performer;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        performer = [[_NSInputFeedbackNullPerformer alloc] init];
    });
    return performer;
}
@end
