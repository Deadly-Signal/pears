// SPDX-License-Identifier: MIT
#import <AppKit/NSIntelligenceUIPlatterView.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>
static char PearsPlatterCornerKey, PearsPlatterClipKey;
static double PearsFraction(double value) { return isfinite(value) ? fmin(1.0, fmax(0.0, value)) : 0.0; }
@implementation _NSIntelligenceUIPlatterView
+ (id)defaultAnimationForKey:(NSString *)key { (void)key; return nil; }
- (instancetype)initWithFrame:(NSRect)frame { self = [super initWithFrame:frame]; if (self) self.wantsLayer = YES; return self; }
- (BOOL)hasInteriorLight { return hasInteriorLight; } - (void)setHasInteriorLight:(BOOL)v { hasInteriorLight = v; [self setNeedsDisplay:YES]; }
- (BOOL)hasExteriorLight { return hasExteriorLight; } - (void)setHasExteriorLight:(BOOL)v { hasExteriorLight = v; [self setNeedsDisplay:YES]; }
- (BOOL)bordered { return _isBordered; } - (BOOL)isBordered { return _isBordered; } - (void)setBordered:(BOOL)v { _isBordered = v; [self setNeedsDisplay:YES]; }
- (BOOL)indicatesIndeterminateProgress { return indicatesIndeterminateProgress; } - (void)setIndicatesIndeterminateProgress:(BOOL)v { indicatesIndeterminateProgress = v; [self setNeedsDisplay:YES]; }
- (BOOL)usesAudioLevels { return usesAudioLevels; } - (void)setUsesAudioLevels:(BOOL)v { usesAudioLevels = v; [self setNeedsDisplay:YES]; }
- (double)audioLevel { return audioLevel; } - (void)setAudioLevel:(double)v { audioLevel = PearsFraction(v); [self setNeedsDisplay:YES]; }
- (double)_interiorLightFraction { return _interiorLightFraction; } - (void)set_interiorLightFraction:(double)v { _interiorLightFraction = PearsFraction(v); [self setNeedsDisplay:YES]; }
- (double)_exteriorLightFraction { return _exteriorLightFraction; } - (void)set_exteriorLightFraction:(double)v { _exteriorLightFraction = PearsFraction(v); [self setNeedsDisplay:YES]; }
- (double)_borderFraction { return _borderFraction; } - (void)set_borderFraction:(double)v { _borderFraction = PearsFraction(v); [self setNeedsDisplay:YES]; }
- (double)_indeterminateIndicatorFraction { return _indeterminateIndicatorFraction; } - (void)set_indeterminateIndicatorFraction:(double)v { _indeterminateIndicatorFraction = PearsFraction(v); [self setNeedsDisplay:YES]; }
- (NSView *)contentView { return _contentView; }
- (void)setContentView:(NSView *)view { if (_contentView == view) return; [_contentView removeFromSuperview]; _contentView = view; if (view) { [self addSubview:view]; view.frame = self.bounds; } [self setNeedsLayout:YES]; }
- (double)cornerRadius { return [objc_getAssociatedObject(self, &PearsPlatterCornerKey) doubleValue]; }
- (void)setCornerRadius:(double)v { objc_setAssociatedObject(self, &PearsPlatterCornerKey, @(isfinite(v) ? fmax(v, 0.0) : 0.0), OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self setNeedsDisplay:YES]; }
- (BOOL)clipsToBounds { return [objc_getAssociatedObject(self, &PearsPlatterClipKey) boolValue]; }
- (void)setClipsToBounds:(BOOL)v { objc_setAssociatedObject(self, &PearsPlatterClipKey, @(v), OBJC_ASSOCIATION_RETAIN_NONATOMIC); id layer = [self layer]; if (layer) ((void (*)(id, SEL, BOOL))objc_msgSend)(layer, NSSelectorFromString(@"setMasksToBounds:"), v); }
- (void)layout { [super layout]; _contentView.frame = self.bounds; }
- (void)drawRect:(NSRect)dirtyRect
{
    [super drawRect:dirtyRect];
    NSRect rect = NSIntersectionRect(self.bounds, dirtyRect);
    if (NSIsEmptyRect(rect)) return;
    // TODO: Replace this host-independent tint approximation with Tahoe's animated layered lighting.
    [[NSColor colorWithCalibratedWhite:0.18 alpha:0.10 + 0.14 * audioLevel] setFill];
    NSRectFill(rect);
    if (_isBordered || _borderFraction > 0.0) {
        [[NSColor colorWithCalibratedWhite:1.0 alpha:0.12 + 0.35 * _borderFraction] setFill];
        NSRectFill(NSMakeRect(rect.origin.x, rect.origin.y, rect.size.width, 1.0));
        NSRectFill(NSMakeRect(rect.origin.x, NSMaxY(rect) - 1.0, rect.size.width, 1.0));
    }
}
- (void)shimmer { [self setNeedsDisplay:YES]; }
- (void)shimmerFromEdge:(NSUInteger)edge { (void)edge; [self shimmer]; }
- (void)shimmerFromPoint:(NSPoint)point { (void)point; [self shimmer]; }
@end
