// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>

typedef NS_ENUM(NSUInteger, NSAnimationCurve) {
    NSAnimationEaseInOut = 0,
    NSAnimationEaseIn = 1,
    NSAnimationEaseOut = 2,
    NSAnimationLinear = 3,
    NSAnimationEaseInOutExponential = 4
};

typedef NS_ENUM(NSUInteger, NSAnimationBlockingMode) {
    NSAnimationBlocking = 0,
    NSAnimationNonblocking = 1,
    NSAnimationNonblockingThreaded = 2
};

@class NSArray;
@class NSAnimation;
@class NSAnimationContext;

typedef void (^NSAnimationGroupBlock)(NSAnimationContext *context);
typedef void (^NSAnimationCompletionHandler)(void);

@protocol NSAnimationDelegate <NSObject>
@optional
- (void)animation:(NSAnimation *)animation didReachProgressMark:(float)mark;
- (float)animation:(NSAnimation *)animation valueForProgress:(float)progress;
- (void)animationDidEnd:(NSAnimation *)animation;
- (void)animationDidStop:(NSAnimation *)animation;
- (signed char)animationShouldStart:(NSAnimation *)animation;
@end

@interface NSAnimationContext : NSObject
+ (NSAnimationContext *)currentContext;
+ (BOOL)_hasActiveGrouping;
+ (void)addCommitHandler:(NSAnimationCompletionHandler)handler;
+ (void)beginGrouping;
+ (void)endGrouping;
+ (void)runAnimationGroup:(NSAnimationGroupBlock)changes;
+ (void)runAnimationGroup:(NSAnimationGroupBlock)changes
       completionHandler:(NSAnimationCompletionHandler)completionHandler;
+ (void)flush;
@property (nonatomic) BOOL allowsAsynchronousAnimation;
@property (nonatomic) double duration;
@property (nonatomic, strong) id timingFunction;
@property (nonatomic) BOOL allowsImplicitAnimation;
@property (nonatomic, strong) id animationProvider;
@property (nonatomic, copy) NSAnimationCompletionHandler completionHandler;
@property (nonatomic, readonly, getter=isActive) BOOL active;
@property (nonatomic, readonly, getter=isExplicit) BOOL explicit;
@property (nonatomic, readonly, getter=isImplicit) BOOL implicit;
@end

@interface NSAnimation : NSObject {
@private
    double _duration;
    float _currentProgress;
    float _framesPerSecond;
    id _delegate;
    id _displayLink;
    double _startTime;
    id _progressMarks;
    id _startAnimation;
    float _startProgressTrigger;
    id _stopAnimation;
    float _stopProgressTrigger;
    id _scheduledRunLoop;
    id _progressHandler;
    int _nextProgressMark;
    struct {
        unsigned int delegateAnimationShouldStart:1;
        unsigned int delegateAnimationDidStop:1;
        unsigned int delegateAnimationDidEnd:1;
        unsigned int delegateAnimationValueForProgress:1;
        unsigned int delegateAnimationDidReachProgressMark:1;
        unsigned int animating:1;
        unsigned int blocking:1;
        unsigned int sendProgressAllTheTime:1;
        unsigned int animationCurve:8;
        unsigned int animationBlockingMode:2;
        unsigned int reserved:14;
    } _aFlags;
}
- (instancetype)initWithDuration:(double)duration animationCurve:(NSAnimationCurve)curve;
- (void)startAnimation;
- (void)stopAnimation;
@property (nonatomic) double duration;
@property (nonatomic) NSAnimationBlockingMode animationBlockingMode;
@property (nonatomic) float frameRate;
@property (nonatomic) NSAnimationCurve animationCurve;
@property (nonatomic) float currentProgress;
@property (nonatomic, readonly, getter=isAnimating) signed char animating;
@property (nonatomic, readonly) float currentValue;
@property (nonatomic, weak) id<NSAnimationDelegate> delegate;
@property (nonatomic, copy) NSArray *progressMarks;
@property (nonatomic, readonly, copy) NSArray *runLoopModesForAnimating;
- (void)addProgressMark:(float)progress;
- (void)removeProgressMark:(float)progress;
- (void)startWhenAnimation:(NSAnimation *)animation reachesProgress:(float)progress;
- (void)stopWhenAnimation:(NSAnimation *)animation reachesProgress:(float)progress;
@end
