// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowTransformAnimation.h>
#import <math.h>

@implementation _NSWindowTransformAnimation
+ (instancetype)windowTransformAnimationWithWindow:(id)window type:(long long)type interruptingAnimation:(id)animation {
    return [[self alloc] initWithWindow:window animatingWindow:window type:type interruptingAnimation:animation];
}
- (instancetype)initWithWindow:(id)window animatingWindow:(id)animatingWindow type:(long long)type interruptingAnimation:(id)animation {
    self = [super init];
    if (self) {
        _originalWindow = window;
        _animatingWindow = animatingWindow;
        _type = (unsigned long long)type;
        _scaleAmount = 1.0;
        (void)animation;
    }
    return self;
}
- (id)window { return _animatingWindow; }
- (id)originalWindow { return _originalWindow; }
- (double)currentAnimationAlpha { return _currentAnimationAlpha; }
- (struct CGPoint)startPoint { return _startPoint; }
- (void)setStartPoint:(struct CGPoint)point { _startPoint = point; }
- (struct CGPoint)anchorPoint { return _anchorPoint; }
- (void)setAnchorPoint:(struct CGPoint)point { _anchorPoint = point; }
- (struct CGPoint)normalizedAnchorPoint { return _anchorPoint; }
- (void)setNormalizedAnchorPoint:(struct CGPoint)point { _anchorPoint = point; }
- (double)_scaleAmount { return _scaleAmount; }
- (void)_setScaleAmount:(double)amount { _scaleAmount = isfinite(amount) ? amount : 1.0; }
- (signed char)_animatesAlpha { return _animateAlpha != 0; }
- (void)_setAnimatesAlpha:(signed char)value { _animateAlpha = value != 0; }
- (signed char)_ignoresRequestsToSetCurrentProgress { return _ignoresRequestsToSetCurrentProgress != 0; }
- (void)_setIgnoresRequestsToSetCurrentProgress:(signed char)value { _ignoresRequestsToSetCurrentProgress = value != 0; }
- (void)setCompletionBlock:(void (^)(void))block { _completionBlock = [block copy]; }
- (void)setAnimationAlphaValue:(double)value
{
    if (!isfinite(value)) return;
    _currentAnimationAlpha = fmin(1.0, fmax(0.0, value));
}
- (void)setCurrentProgress:(float)progress {
    if (_ignoresRequestsToSetCurrentProgress) return;
    [super setCurrentProgress:progress];
    if (_animateToProgress != nil) _animateToProgress(self.currentProgress);
    if (self.currentProgress >= 1.0f && _completionBlock != nil) {
        void (^completion)(void) = _completionBlock;
        _completionBlock = nil;
        completion();
    }
}
// TODO: Apply transforms after the Core Animation / WindowServer transaction
// bridge is available; current window services expose no transform operation.
- (void)finishConfiguration
{
    if (!isfinite(_scaleAmount) || _scaleAmount <= 0.0)
        _scaleAmount = 1.0;
    if (!isfinite(_currentAnimationAlpha))
        _currentAnimationAlpha = 1.0;
}
- (void)reconfigureAnimationBlock {}
- (signed char)isOrderFrontAnimation { return _type == 0; }
- (signed char)isOrderOutAnimation { return _type == 1; }
- (void)startAnimation {
    [super startAnimation];
}
@end
