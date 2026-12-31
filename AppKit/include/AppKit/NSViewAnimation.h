// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSAnimation.h>

@class NSArray;
@class NSMapTable;
@class NSString;
@class NSView;

FOUNDATION_EXPORT NSString * const NSViewAnimationTargetKey;
FOUNDATION_EXPORT NSString * const NSViewAnimationStartFrameKey;
FOUNDATION_EXPORT NSString * const NSViewAnimationEndFrameKey;
FOUNDATION_EXPORT NSString * const NSViewAnimationEffectKey;
FOUNDATION_EXPORT NSString * const NSViewAnimationFadeInEffect;
FOUNDATION_EXPORT NSString * const NSViewAnimationFadeOutEffect;

@interface NSViewAnimation : NSAnimation {
@private
    NSArray *_viewAnimations;
    NSMapTable *_viewAnimationInfo;
    NSMapTable *_windowAnimationInfo;
}
- (instancetype)initWithViewAnimations:(NSArray *)animations;
@property (nonatomic, copy) NSArray *viewAnimations;
- (void)blockingProgress;
@end
