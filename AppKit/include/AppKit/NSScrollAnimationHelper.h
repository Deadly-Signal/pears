// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSAnimation.h>
#import <Foundation/NSGeometry.h>

@class NSScrollAnimationHelper;
@protocol NSScrollAnimationHelperDelegate <NSObject>
@optional
- (void)scrollAnimationHelper:(NSScrollAnimationHelper *)helper scrollToPoint:(NSPoint)point;
@end

@interface NSScrollAnimationHelper : NSAnimation {
@private
    id<NSScrollAnimationHelperDelegate> _scrollDelegate;
    void (^_completionHandler)(void);
    NSPoint _startPoint;
    NSPoint _endPoint;
    struct {
        unsigned int logPerformanceAnalysis:1;
        unsigned int logPerformanceAnalysisInProgress:1;
        unsigned int isScrollDueToUserAction:1;
        unsigned int delegateRespondsTo_setIsScrollDueToUserAction:1;
        unsigned int reserved:28;
    } _flags;
    void (^_focusNavigationRetryHandler)(void);
}
- (instancetype)initWithDelegate:(id<NSScrollAnimationHelperDelegate>)delegate;
- (NSPoint)targetOrigin;
- (void)scrollToPoint:(NSPoint)point;
- (void)changeDestinationToPoint:(NSPoint)point;
- (signed char)_isAnimating;
- (void)setIsScrollDueToUserAction:(signed char)action;
- (void)setLogPerformanceAnalysis:(signed char)enabled;
@property (nonatomic, copy) void (^completionHandler)(void);
@property (nonatomic, copy) void (^focusNavigationRetryHandler)(void);
@end
