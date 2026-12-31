// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSAnimation.h>
#import <CoreGraphics/CGGeometry.h>
@class NSDictionary, NSArray;
@interface _NSWindowTransformAnimation : NSAnimation {
@private
    id _animatingWindow;
    id _caAnimation;
    id _originalWindow;
    void (^_animateToProgress)(float);
    void *_lastStepTransaction;
    double _currentAnimationAlpha;
    unsigned long long _type;
    struct CGPoint _startPoint;
    struct CGPoint _anchorPoint;
    id _space;
    void (^_completionBlock)(void);
    double _scaleAmount;
    unsigned int _animateAlpha:1;
    unsigned int _originalHasParentWindow:1;
    unsigned int _ignoresRequestsToSetCurrentProgress:1;
    unsigned int _windowTransformAnimationReservedFlags:29;
    unsigned int _observingWindowForChanges:1;
    NSDictionary *_cachedWindowBaseAlphas;
    NSDictionary *_cachedWindowTransformAnchors;
    id _originalWindowFence;
    NSArray *_fencedWindows;
    NSArray *_frozenWindows;
}
+ (instancetype)windowTransformAnimationWithWindow:(id)window type:(long long)type interruptingAnimation:(id)animation;
- (instancetype)initWithWindow:(id)window animatingWindow:(id)animatingWindow type:(long long)type interruptingAnimation:(id)animation;
- (void)setCompletionBlock:(void (^)(void))block;
- (void)setAnimationAlphaValue:(double)value;
- (void)finishConfiguration;
- (void)reconfigureAnimationBlock;
- (signed char)isOrderFrontAnimation;
- (signed char)isOrderOutAnimation;
@property (nonatomic, readonly) double currentAnimationAlpha;
@property (nonatomic) struct CGPoint startPoint;
@property (nonatomic) struct CGPoint anchorPoint;
@property (nonatomic) struct CGPoint normalizedAnchorPoint;
@property (nonatomic, readonly) id window;
@property (nonatomic, readonly) id originalWindow;
@property (nonatomic, setter=_setScaleAmount:) double _scaleAmount;
@property (nonatomic, setter=_setAnimatesAlpha:) signed char _animatesAlpha;
@property (nonatomic, setter=_setIgnoresRequestsToSetCurrentProgress:) signed char _ignoresRequestsToSetCurrentProgress;
@end
