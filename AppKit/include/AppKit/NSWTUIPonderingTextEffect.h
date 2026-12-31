// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSRange.h>
@class _NSWTUITextEffectView, _NSWTUIDirectionalLightEffectView, _NSWTUITextChunk, CALayer;
@protocol _NSWTUITextEffect <NSObject>
- (void)invalidate:(BOOL)invalidate;
- (void)startAnimationWith:(id)value;
- (void)updateAnimationForTimeDelta:(double)delta;
- (void)updateSnapshot:(id)snapshot;
@end
@interface _NSWTUIPonderingTextEffect : NSObject <_NSWTUITextEffect> {
@private
    _NSWTUITextEffectView *_effectView;
    _NSWTUIDirectionalLightEffectView *_lightingEffectView;
    CALayer *_maskLayer;
    NSRange _range;
}
@property (retain, nonatomic) _NSWTUIDirectionalLightEffectView *lightingEffectView;
@property (retain, nonatomic) CALayer *maskLayer;
@property NSRange range;
@property (weak) _NSWTUITextEffectView *effectView;
@property (retain) _NSWTUITextChunk *chunk;
- (instancetype)initWithRange:(NSRange)range effectView:(_NSWTUITextEffectView *)view;
- (void)invalidate:(BOOL)invalidate;
- (void)startAnimationWith:(id)value;
- (void)updateAnimationForTimeDelta:(double)delta;
- (void)updateSnapshot:(id)snapshot;
@end
