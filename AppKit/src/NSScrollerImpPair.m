// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollView.h>
#import <AppKit/NSScrollerImpPair.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static char PearsPairScrollViewKey, PearsPairDelegateKey, PearsPairVerticalKey;
static char PearsPairHorizontalKey, PearsPairFlippedKey, PearsPairStyleKey;
static char PearsPairKnobStyleKey, PearsPairGestureKey, PearsPairKnobColorKey;
static char PearsPairTrackColorKey;

@implementation NSScrollerImpPair
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        [self setScrollerStyle:NSScrollerStyleOverlay];
        [self setScrollerKnobStyle:NSScrollerKnobStyleDefault];
    }
    return self;
}
- (NSScrollView *)scrollView { return objc_getAssociatedObject(self, &PearsPairScrollViewKey); }
- (void)setScrollView:(NSScrollView *)value { objc_setAssociatedObject(self, &PearsPairScrollViewKey, value, OBJC_ASSOCIATION_ASSIGN); }
- (id<NSScrollerImpPairDelegate>)delegate { return objc_getAssociatedObject(self, &PearsPairDelegateKey); }
- (void)setDelegate:(id<NSScrollerImpPairDelegate>)value { objc_setAssociatedObject(self, &PearsPairDelegateKey, value, OBJC_ASSOCIATION_ASSIGN); }
- (NSScrollerImp *)verticalScrollerImp { return objc_getAssociatedObject(self, &PearsPairVerticalKey); }
- (void)setVerticalScrollerImp:(NSScrollerImp *)value { objc_setAssociatedObject(self, &PearsPairVerticalKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSScrollerImp *)horizontalScrollerImp { return objc_getAssociatedObject(self, &PearsPairHorizontalKey); }
- (void)setHorizontalScrollerImp:(NSScrollerImp *)value { objc_setAssociatedObject(self, &PearsPairHorizontalKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)isFlipped { return [objc_getAssociatedObject(self, &PearsPairFlippedKey) boolValue]; }
- (void)setFlipped:(BOOL)value { objc_setAssociatedObject(self, &PearsPairFlippedKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (NSScrollerStyle)scrollerStyle { return [objc_getAssociatedObject(self, &PearsPairStyleKey) longLongValue]; }
- (void)setScrollerStyle:(NSScrollerStyle)value
{
    objc_setAssociatedObject(self, &PearsPairStyleKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.verticalScrollerImp = [NSScrollerImp scrollerImpWithStyle:value controlSize:0 horizontal:NO replacingScrollerImp:self.verticalScrollerImp];
    self.horizontalScrollerImp = [NSScrollerImp scrollerImpWithStyle:value controlSize:0 horizontal:YES replacingScrollerImp:self.horizontalScrollerImp];
}
- (NSScrollerKnobStyle)scrollerKnobStyle { return [objc_getAssociatedObject(self, &PearsPairKnobStyleKey) longLongValue]; }
- (void)setScrollerKnobStyle:(NSScrollerKnobStyle)value { objc_setAssociatedObject(self, &PearsPairKnobStyleKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); self.verticalScrollerImp.knobStyle = value; self.horizontalScrollerImp.knobStyle = value; }
- (NSColor *)scrollerKnobColor { return objc_getAssociatedObject(self, &PearsPairKnobColorKey); }
- (void)setScrollerKnobColor:(NSColor *)value { objc_setAssociatedObject(self, &PearsPairKnobColorKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); self.verticalScrollerImp.knobColor = value; self.horizontalScrollerImp.knobColor = value; }
- (NSColor *)scrollerTrackColor { return objc_getAssociatedObject(self, &PearsPairTrackColorKey); }
- (void)setScrollerTrackColor:(NSColor *)value { objc_setAssociatedObject(self, &PearsPairTrackColorKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); self.verticalScrollerImp.trackColor = value; self.horizontalScrollerImp.trackColor = value; }
- (BOOL)isInScrollGesture { return [objc_getAssociatedObject(self, &PearsPairGestureKey) boolValue]; }
- (BOOL)overlayScrollersShown { return self.verticalScrollerImp.knobAlpha > 0.0 || self.horizontalScrollerImp.knobAlpha > 0.0; }
- (void)beginScrollGesture { objc_setAssociatedObject(self, &PearsPairGestureKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (void)endScrollGesture { objc_setAssociatedObject(self, &PearsPairGestureKey, @NO, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (void)cancelScrollGesture { [self endScrollGesture]; }
- (void)contentAreaScrolled { self.verticalScrollerImp.knobAlpha = 1.0; self.horizontalScrollerImp.knobAlpha = 1.0; }
- (void)contentAreaDidResize { [self.verticalScrollerImp invalidate]; [self.horizontalScrollerImp invalidate]; }
- (void)contentAreaDidHide { self.verticalScrollerImp.enabled = NO; self.horizontalScrollerImp.enabled = NO; }
- (void)contentAreaDidUnhide { self.verticalScrollerImp.enabled = YES; self.horizontalScrollerImp.enabled = YES; }
- (void)contentAreaWillDraw { [self.verticalScrollerImp invalidate]; [self.horizontalScrollerImp invalidate]; }
- (void)flashScrollers { [self contentAreaScrolled]; }
- (void)hideOverlayScrollers { self.verticalScrollerImp.knobAlpha = 0.0; self.horizontalScrollerImp.knobAlpha = 0.0; }
- (void)endTrackingInScrollerImp:(NSScrollerImp *)imp { imp.tracking = NO; }
@end
