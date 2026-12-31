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
    // Do not leave the public self-retention cycle behind when the rendering
    // backend is unavailable. The callback payload is retained for ABI/API
    // compatibility, but no completion callback is synthesized here.
    _poofWindowImageView = nil;
    _poofWindow = nil;
    self.selfRetainedPoof = nil;
    // TODO: Connect NSPoofView rendering and completion delivery when the
    // private poof-window creation and callback contract are exposed.
}
@end
