// SPDX-License-Identifier: MIT
#import <AppKit/NSWTUIPonderingTextEffect.h>
#import <AppKit/NSWTUITextEffectView.h>
#import <AppKit/NSWTUITextChunk.h>
#import <AppKit/NSWTUIDirectionalLightEffectView.h>
#import <Foundation/NSTimer.h>
#import <objc/message.h>
#import <objc/runtime.h>
static char PearsPonderingChunkKey;
@implementation _NSWTUIPonderingTextEffect
- (instancetype)initWithRange:(NSRange)range effectView:(_NSWTUITextEffectView *)view { self = [super init]; if (self) { _range = range; _effectView = view; } return self; }
- (NSRange)range { return _range; }
- (void)setRange:(NSRange)range { _range = range; [_effectView setNeedsDisplay:YES]; }
- (_NSWTUITextEffectView *)effectView { return _effectView; }
- (void)setEffectView:(_NSWTUITextEffectView *)view { _effectView = view; }
- (_NSWTUIDirectionalLightEffectView *)lightingEffectView { return _lightingEffectView; }
- (void)setLightingEffectView:(_NSWTUIDirectionalLightEffectView *)view { _lightingEffectView = view; }
- (CALayer *)maskLayer { return _maskLayer; }
- (void)setMaskLayer:(CALayer *)layer
{
    _maskLayer = layer;
    id hostLayer = [_lightingEffectView layer];
    if (hostLayer)
        ((void (*)(id, SEL, id))objc_msgSend)(hostLayer, NSSelectorFromString(@"setMask:"), layer);
}
- (_NSWTUITextChunk *)chunk { return objc_getAssociatedObject(self, &PearsPonderingChunkKey); }
- (void)setChunk:(_NSWTUITextChunk *)chunk { objc_setAssociatedObject(self, &PearsPonderingChunkKey, chunk, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (void)invalidate:(BOOL)invalidate { if (invalidate) { [_lightingEffectView.effectTimer invalidate]; _lightingEffectView.effectTimer = nil; } [_effectView setNeedsDisplay:YES]; }
- (void)startAnimationWith:(id)value { (void)value; [_lightingEffectView initiateLightingEffect]; }
- (void)updateAnimationForTimeDelta:(double)delta { (void)delta; [_effectView setNeedsDisplay:YES]; }
- (void)updateSnapshot:(id)snapshot
{
    // Native text-range rasterization is private; use a supplied layer as the
    // best-effort mask and otherwise retain the current mask.
    if ([snapshot isKindOfClass:NSClassFromString(@"CALayer")])
        self.maskLayer = snapshot;
    [_effectView setNeedsDisplay:YES];
}
@end
