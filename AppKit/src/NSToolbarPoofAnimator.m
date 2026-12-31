// SPDX-License-Identifier: MIT
#import <AppKit/NSToolbarPoofAnimator.h>
#import <Foundation/NSDictionary.h>
@implementation NSToolbarPoofAnimator
+ (void)runPoofAtPoint:(NSPoint)point { [self runPoofAtPoint:point withSize:NSMakeSize(32.0, 32.0) callbackInfo:nil]; }
+ (void)runPoofAtPoint:(NSPoint)point withSize:(NSSize)size callbackInfo:(NSDictionary *)info {
    NSToolbarPoofAnimator *animator = [[self alloc] initAtPoint:point withSize:size callbackInfo:info];
    animator.selfRetainedPoof = animator;
    [animator runPoof];
}
- (instancetype)initAtPoint:(NSPoint)point withSize:(NSSize)size callbackInfo:(NSDictionary *)info {
    (void)point;
    (void)size;
    self = [super init];
    if (self) _callbackInfo = [info copy];
    return self;
}
- (NSToolbarPoofAnimator *)selfRetainedPoof { return _selfRetainedPoof; }
- (void)setSelfRetainedPoof:(NSToolbarPoofAnimator *)poof { _selfRetainedPoof = poof; }
- (void)runPoof {
    // TODO: Render the poof window animation and release self-retention on completion.
}
@end
