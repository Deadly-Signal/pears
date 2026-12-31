// SPDX-License-Identifier: MIT
#import <AppKit/NSWTUIDirectionalLightEffectView.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSTimer.h>
#import <objc/message.h>
#import <math.h>
@implementation _NSWTUIDirectionalLightEffectView
- (instancetype)initWithPalette:(NSArray *)palette { self = [super initWithFrame:NSZeroRect]; if (self) { self.palette = palette; [self _commonInit]; } return self; }
- (id)_commonInit { self.wantsLayer = YES; if (!_gradientLayer) _gradientLayer = ((id (*)(id, SEL))objc_msgSend)(NSClassFromString(@"CAGradientLayer"), @selector(layer)); [self _commonLayout]; return self; }
- (NSArray *)palette { return _palette; }
- (void)setPalette:(NSArray *)palette { _palette = [palette copy]; if (_gradientLayer) ((void (*)(id, SEL, id))objc_msgSend)(_gradientLayer, NSSelectorFromString(@"setColors:"), _palette); [self setNeedsDisplay:YES]; }
- (CAGradientLayer *)gradientLayer { return _gradientLayer; }
- (void)setGradientLayer:(CAGradientLayer *)layer { _gradientLayer = layer; [self _commonLayout]; }
- (NSTimer *)effectTimer { return _effectTimer; }
- (void)setEffectTimer:(NSTimer *)timer { if (_effectTimer == timer) return; [_effectTimer invalidate]; _effectTimer = timer; }
- (void)layout { [super layout]; [self _commonLayout]; }
- (void)_commonLayout
{
    if (_gradientLayer)
        ((void (*)(id, SEL, NSRect))objc_msgSend)(_gradientLayer, NSSelectorFromString(@"setFrame:"), self.bounds);
    id hostLayer = [self layer];
    id superlayer = _gradientLayer ? ((id (*)(id, SEL))objc_msgSend)(_gradientLayer, NSSelectorFromString(@"superlayer")) : nil;
    if (hostLayer && _gradientLayer && superlayer != hostLayer)
        ((void (*)(id, SEL, id))objc_msgSend)(hostLayer, NSSelectorFromString(@"addSublayer:"), _gradientLayer);
}
- (void)applyMaskLayer:(id)layer { if (_gradientLayer) ((void (*)(id, SEL, id))objc_msgSend)(_gradientLayer, NSSelectorFromString(@"setMask:"), layer); }
- (void)initiateLightingEffect { if (!_effectTimer) _effectTimer = [NSTimer scheduledTimerWithTimeInterval:0.08 target:self selector:@selector(_strobe) userInfo:@{} repeats:YES]; }
- (void)_strobe
{
    if (!_gradientLayer) return;
    // A smooth, bounded sweep is a safe fallback for Tahoe's unavailable
    // private lighting timing curve.
    double phase = fmod([NSDate timeIntervalSinceReferenceDate] * 0.42, 1.0);
    NSArray *locations = @[
        @(fmax(0.0, phase - 0.28)),
        @(phase),
        @(fmin(1.0, phase + 0.28))
    ];
    ((void (*)(id, SEL, id))objc_msgSend)(_gradientLayer,
        NSSelectorFromString(@"setLocations:"), locations);
    [self setNeedsDisplay:YES];
}
- (void)dealloc { [_effectTimer invalidate]; }
@end
