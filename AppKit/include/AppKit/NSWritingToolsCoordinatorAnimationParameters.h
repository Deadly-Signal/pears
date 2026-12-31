// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
@interface NSWritingToolsCoordinatorAnimationParameters : NSObject {
@private
    double _delay;
    double _duration;
    id _progressHandler;
    id _completionHandler;
}
@property (readonly) double duration;
@property (readonly) double delay;
@property (copy) id progressHandler;
@property (copy) id completionHandler;
- (instancetype)initWithDelay:(double)delay duration:(double)duration;
@end
