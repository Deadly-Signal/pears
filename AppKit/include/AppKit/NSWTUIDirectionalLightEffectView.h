// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSWTUIView.h>
@class CAGradientLayer, NSTimer, NSArray;
@interface _NSWTUIDirectionalLightEffectView : _NSWTUIView {
@private NSArray *_palette; CAGradientLayer *_gradientLayer; NSTimer *_effectTimer;
}
@property (retain, nonatomic) CAGradientLayer *gradientLayer;
@property (retain, nonatomic) NSTimer *effectTimer;
@property (copy, nonatomic) NSArray *palette;
- (instancetype)initWithPalette:(NSArray *)palette;
- (id)_commonInit;
- (void)_commonLayout;
- (void)layout;
- (void)applyMaskLayer:(id)layer;
- (void)initiateLightingEffect;
- (void)_strobe;
@end
