// SPDX-License-Identifier: MIT
#import <AppKit/NSWritingToolsCoordinatorAnimationParameters.h>
#import <math.h>

@implementation NSWritingToolsCoordinatorAnimationParameters
- (instancetype)initWithDelay:(double)delay duration:(double)duration
{
    self = [super init];
    if (self != nil) {
        _delay = isfinite(delay) && delay > 0.0 ? delay : 0.0;
        _duration = isfinite(duration) && duration > 0.0 ? duration : 0.0;
    }
    return self;
}
- (double)delay { return _delay; }
- (double)duration { return _duration; }
- (id)progressHandler { return _progressHandler; }
- (void)setProgressHandler:(id)handler { _progressHandler = [handler copy]; }
- (id)completionHandler { return _completionHandler; }
- (void)setCompletionHandler:(id)handler { _completionHandler = [handler copy]; }
- (void)dealloc { _progressHandler = nil; _completionHandler = nil; }
@end
