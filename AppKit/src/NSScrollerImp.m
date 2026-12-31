// SPDX-License-Identifier: MIT
#import <AppKit/NSScrollerImp.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsImpTargetKey, PearsImpActionKey, PearsImpLayerKey;
static char PearsImpTrackLayerKey, PearsImpKnobLayerKey, PearsImpSizeKey;
static char PearsImpStyleKey, PearsImpKnobStyleKey, PearsImpHorizontalKey;
static char PearsImpDirectionKey, PearsImpBoundsKey, PearsImpEnabledKey;
static char PearsImpAvoidKey, PearsImpValueKey, PearsImpPresentationKey;
static char PearsImpUsePresentationKey, PearsImpProportionKey, PearsImpUIProgressKey;
static char PearsImpExpandProgressKey, PearsImpTrackAlphaKey, PearsImpKnobAlphaKey;
static char PearsImpRolloverKey, PearsImpExpandedKey, PearsImpTrackColorKey;
static char PearsImpKnobColorKey, PearsImpScrollerKey, PearsImpDelegateKey;
static char PearsImpTrackingKey;
static char PearsImpOverlayStateKey;

#define GET_OBJECT(NAME, KEY, TYPE) - (TYPE)NAME { return objc_getAssociatedObject(self, &KEY); }
#define SET_OBJECT(NAME, KEY, TYPE) - (void)set##NAME:(TYPE)value { objc_setAssociatedObject(self, &KEY, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
#define GET_NUM(NAME, KEY, TYPE, SELECTOR, FALLBACK) - (TYPE)NAME { NSNumber *n = objc_getAssociatedObject(self, &KEY); return n != nil ? [n SELECTOR] : (FALLBACK); }
#define SET_NUM(NAME, KEY, TYPE) - (void)set##NAME:(TYPE)value { objc_setAssociatedObject(self, &KEY, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
@implementation NSScrollerImp
@dynamic avoidingOtherScrollerThumb;
- (void)_setScrollerStyleValue:(NSScrollerStyle)value
{ objc_setAssociatedObject(self, &PearsImpStyleKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
+ (Class)scrollerImpClassForStyle:(NSScrollerStyle)style controlSize:(unsigned long long)size { (void)style; (void)size; return self; }
+ (instancetype)scrollerImpWithStyle:(NSScrollerStyle)style controlSize:(unsigned long long)size horizontal:(BOOL)horizontal replacingScrollerImp:(NSScrollerImp *)imp
{
    NSScrollerImp *result = [[self alloc] init];
    [result _setScrollerStyleValue:style];
    objc_setAssociatedObject(result, &PearsImpSizeKey, @(size), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    result.horizontal = horizontal;
    result.enabled = YES;
    result.knobProportion = 0.1;
    result.trackAlpha = 1.0;
    result.knobAlpha = 1.0;
    if (imp != nil) {
        result.doubleValue = imp.doubleValue;
        result.knobProportion = imp.knobProportion;
    }
    return result;
}
+ (double)scrollerWidth { return [NSScroller scrollerWidth]; }
+ (double)scrollerWidthForControlSize:(unsigned long long)size scrollerStyle:(NSScrollerStyle)style { return [NSScroller scrollerWidthForControlSize:size scrollerStyle:style]; }
GET_OBJECT(target, PearsImpTargetKey, id)
- (void)setTarget:(id)value { objc_setAssociatedObject(self, &PearsImpTargetKey, value, OBJC_ASSOCIATION_ASSIGN); }
- (SEL)action { return (SEL)[objc_getAssociatedObject(self, &PearsImpActionKey) pointerValue]; }
- (void)setAction:(SEL)value { objc_setAssociatedObject(self, &PearsImpActionKey, [NSValue valueWithPointer:(const void *)value], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
GET_OBJECT(layer, PearsImpLayerKey, CALayer *) SET_OBJECT(Layer, PearsImpLayerKey, CALayer *)
GET_OBJECT(trackLayer, PearsImpTrackLayerKey, CALayer *) SET_OBJECT(TrackLayer, PearsImpTrackLayerKey, CALayer *)
GET_OBJECT(knobLayer, PearsImpKnobLayerKey, CALayer *) SET_OBJECT(KnobLayer, PearsImpKnobLayerKey, CALayer *)
GET_NUM(controlSize, PearsImpSizeKey, unsigned long long, unsignedLongLongValue, 0)
GET_NUM(scrollerStyle, PearsImpStyleKey, NSScrollerStyle, longLongValue, NSScrollerStyleOverlay)
SET_NUM(ScrollerStyle, PearsImpStyleKey, NSScrollerStyle)
GET_NUM(knobStyle, PearsImpKnobStyleKey, NSScrollerKnobStyle, longLongValue, NSScrollerKnobStyleDefault)
SET_NUM(KnobStyle, PearsImpKnobStyleKey, NSScrollerKnobStyle)
GET_NUM(horizontal, PearsImpHorizontalKey, BOOL, boolValue, NO)
SET_NUM(Horizontal, PearsImpHorizontalKey, BOOL)
- (BOOL)isHorizontal { return self.horizontal; }
GET_NUM(userInterfaceLayoutDirection, PearsImpDirectionKey, long long, longLongValue, 0)
SET_NUM(UserInterfaceLayoutDirection, PearsImpDirectionKey, long long)
GET_NUM(boundsSize, PearsImpBoundsKey, NSSize, sizeValue, NSZeroSize)
- (void)setBoundsSize:(NSSize)value { objc_setAssociatedObject(self, &PearsImpBoundsKey, [NSValue valueWithSize:value], OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
GET_NUM(enabled, PearsImpEnabledKey, BOOL, boolValue, YES)
SET_NUM(Enabled, PearsImpEnabledKey, BOOL)
- (BOOL)isEnabled { return self.enabled; }
GET_NUM(avoidingOtherScrollerThumb, PearsImpAvoidKey, BOOL, boolValue, NO)
SET_NUM(AvoidingOtherScrollerThumb, PearsImpAvoidKey, BOOL)
GET_NUM(doubleValue, PearsImpValueKey, double, doubleValue, 0.0)
- (void)setDoubleValue:(double)value
{
    double next = isfinite(value) ? fmin(1.0, fmax(0.0, value)) : 0.0;
    if (fabs(next - self.doubleValue) < 0.000001)
        return;
    objc_setAssociatedObject(self, &PearsImpValueKey, @(next),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self invalidate];
    id delegate = self.delegate;
    if ([delegate respondsToSelector:@selector(scrollerImp:didChangeValue:)])
        [delegate scrollerImp:self didChangeValue:next];
}
GET_NUM(presentationValue, PearsImpPresentationKey, double, doubleValue, 0.0)
SET_NUM(PresentationValue, PearsImpPresentationKey, double)
GET_NUM(usePresentationValue, PearsImpUsePresentationKey, BOOL, boolValue, NO)
SET_NUM(UsePresentationValue, PearsImpUsePresentationKey, BOOL)
- (BOOL)shouldUsePresentationValue { return self.usePresentationValue; }
GET_NUM(knobProportion, PearsImpProportionKey, double, doubleValue, 0.1)
- (void)setKnobProportion:(double)value { objc_setAssociatedObject(self, &PearsImpProportionKey, @(isfinite(value) ? fmin(1.0, fmax(0.0, value)) : 0.1), OBJC_ASSOCIATION_RETAIN_NONATOMIC); [self invalidate]; }
- (double)knobLength
{
    double length = self.trackWidth * self.knobProportion;
    if (!isfinite(length) || length <= 0.0)
        return 0.0;
    return fmin(self.trackWidth, fmax(fmin(self.knobMinLength, self.trackWidth),
                                     length));
}
GET_NUM(uiStateTransitionProgress, PearsImpUIProgressKey, double, doubleValue, 0.0)
SET_NUM(UiStateTransitionProgress, PearsImpUIProgressKey, double)
GET_NUM(expansionTransitionProgress, PearsImpExpandProgressKey, double, doubleValue, 0.0)
SET_NUM(ExpansionTransitionProgress, PearsImpExpandProgressKey, double)
GET_NUM(trackAlpha, PearsImpTrackAlphaKey, double, doubleValue, 1.0)
SET_NUM(TrackAlpha, PearsImpTrackAlphaKey, double)
GET_NUM(knobAlpha, PearsImpKnobAlphaKey, double, doubleValue, 1.0)
SET_NUM(KnobAlpha, PearsImpKnobAlphaKey, double)
GET_NUM(shouldDrawRolloverState, PearsImpRolloverKey, BOOL, boolValue, NO)
SET_NUM(ShouldDrawRolloverState, PearsImpRolloverKey, BOOL)
GET_NUM(expanded, PearsImpExpandedKey, BOOL, boolValue, NO)
SET_NUM(Expanded, PearsImpExpandedKey, BOOL)
- (BOOL)isExpanded { return self.expanded; }
GET_OBJECT(trackColor, PearsImpTrackColorKey, NSColor *) SET_OBJECT(TrackColor, PearsImpTrackColorKey, NSColor *)
GET_OBJECT(knobColor, PearsImpKnobColorKey, NSColor *) SET_OBJECT(KnobColor, PearsImpKnobColorKey, NSColor *)
GET_OBJECT(scroller, PearsImpScrollerKey, NSScroller *)
- (void)setScroller:(NSScroller *)value { objc_setAssociatedObject(self, &PearsImpScrollerKey, value, OBJC_ASSOCIATION_ASSIGN); }
GET_OBJECT(delegate, PearsImpDelegateKey, id)
- (void)setDelegate:(id)value { objc_setAssociatedObject(self, &PearsImpDelegateKey, value, OBJC_ASSOCIATION_ASSIGN); }
GET_NUM(tracking, PearsImpTrackingKey, BOOL, boolValue, NO)
SET_NUM(Tracking, PearsImpTrackingKey, BOOL)
- (BOOL)isTracking { return self.tracking; }
- (double)trackBoxWidth { NSSize size = self.boundsSize; return self.horizontal ? size.height : size.width; }
- (double)trackWidth { NSSize size = self.boundsSize; return self.horizontal ? size.width : size.height; }
- (double)trackSideInset { return 0.0; }
- (double)trackEndInset { return 0.0; }
- (double)knobEndInset { return 0.0; }
- (double)knobMinLength { return fmin(26.0, self.trackWidth); }
- (unsigned long long)usableParts { return self.enabled ? 2 : 0; }
- (BOOL)hitTestForLocalPoint:(NSPoint)point
{ return self.enabled && NSPointInRect(point, [self rectForPart:NSScrollerKnob]); }
- (void)mouseEnteredScroller { self.shouldDrawRolloverState = YES; }
- (void)mouseExitedScroller { self.shouldDrawRolloverState = NO; }
- (void)updateTrackingAreas { }
- (void)removeTrackingAreas { }
- (void)setOverlayScrollerState:(unsigned long long)state forceImmediately:(BOOL)immediately
{
    (void)immediately;
    if (state > 3) state = 0;
    objc_setAssociatedObject(self, &PearsImpOverlayStateKey, @(state), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.knobAlpha = state == 0 ? 0.0 : 1.0;
    self.trackAlpha = state == 0 ? 0.0 : 1.0;
}
- (void)invalidate {
    id layer = (id)self.layer;
    id trackLayer = (id)self.trackLayer;
    id knobLayer = (id)self.knobLayer;
    ((void (*)(id, SEL))objc_msgSend)(layer, @selector(setNeedsDisplay));
    ((void (*)(id, SEL))objc_msgSend)(trackLayer, @selector(setNeedsDisplay));
    ((void (*)(id, SEL))objc_msgSend)(knobLayer, @selector(setNeedsDisplay));
}
- (NSRect)rectForPart:(NSScrollerPart)part
{
    NSRect bounds = NSMakeRect(0, 0, self.boundsSize.width, self.boundsSize.height);
    if (part != NSScrollerKnob) return bounds;
    double length = self.knobLength;
    double travel = fmax(0.0, (self.horizontal ? bounds.size.width : bounds.size.height) - length);
    double value = self.shouldUsePresentationValue ? self.presentationValue :
                                                     self.doubleValue;
    if (!isfinite(value))
        value = self.doubleValue;
    double origin = travel * fmin(1.0, fmax(0.0, value));
    if (self.horizontal) { bounds.origin.x = origin; bounds.size.width = length; }
    else { bounds.origin.y = origin; bounds.size.height = length; }
    return bounds;
}
- (void)drawKnob { [self drawKnobWithAlpha:1.0]; }
- (void)drawKnobWithAlpha:(double)alpha
{
    alpha = isfinite(alpha) ? fmin(1.0, fmax(0.0, alpha)) : 0.0;
    NSRect knob = [self rectForPart:NSScrollerKnob];
    NSColor *color = self.knobColor;
    if (color == nil)
        color = [NSColor colorWithCalibratedWhite:
            self.knobStyle == NSScrollerKnobStyleLight ? 0.78 : 0.42 alpha:1.0];
    [[color colorWithAlphaComponent:alpha * self.knobAlpha] setFill];
    NSRectFill(knob);
}
- (void)drawKnobSlotInRect:(NSRect)rect highlight:(BOOL)highlight { [self drawKnobSlotInRect:rect highlight:highlight alpha:1.0]; }
- (void)drawKnobSlotInRect:(NSRect)rect highlight:(BOOL)highlight alpha:(double)alpha
{
    alpha = isfinite(alpha) ? fmin(1.0, fmax(0.0, alpha)) : 0.0;
    NSColor *color = self.trackColor;
    if (color == nil)
        color = [NSColor colorWithCalibratedWhite:highlight ? 0.25 : 0.5
                                             alpha:highlight ? 0.22 : 0.12];
    [[color colorWithAlphaComponent:alpha * self.trackAlpha] setFill];
    NSRectFill(rect);
}
@end
