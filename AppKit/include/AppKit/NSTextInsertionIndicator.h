// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>

@class NSColor;
@interface NSTextInsertionIndicator : NSView {
@private
    NSColor *_color;
    long long _displayMode;
    long long _currentState;
    unsigned long long _substate;
    id _glowContainer;
    id _glowLayer;
    id _indicatorLayer;
    id _glowEffect;
    id _pendingTrailingGlow;
    id _animatingTrailingGlows;
    void *_waitTimer;
    void *_trackingLoopObserver;
    id _currentAnimation;
    unsigned int _animationCount;
    signed char _isMoving, _isDictating, _isTracking, _disableBlinking, _showsGlow;
    long long _automaticModeOptions;
    id _effectsViewInserter;
}
@property long long displayMode;
@property (copy) NSColor *color;
@property long long automaticModeOptions;
@property (copy) id effectsViewInserter;
+ (BOOL)clipsToBounds;
- (instancetype)initWithFrame:(NSRect)frame;
- (NSRect)indicatorRect;
- (void)updateIndicatorFrame;
- (void)updateCurrentState;
- (void)updateSubstate;
- (void)cancelWaitTimer;
- (void)restartWaitTimer;
- (void)waitForTyping;
- (void)waitForDictation:(BOOL)dictation;
- (void)setMoving:(BOOL)moving;
- (void)setDisableBlinking:(BOOL)disabled;
- (void)setShowsGlow:(BOOL)showsGlow;
- (BOOL)canUpdateState;
- (BOOL)wantsUpdateLayer;
@end
