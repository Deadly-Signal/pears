// SPDX-License-Identifier: MIT
#import <AppKit/NSScroller.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphics.h>
#import <AppKit/NSBezierPath.h>
#import <AppKit/NSAccessibility.h>
#import <AppKit/NSAccessibilityElement.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <math.h>

static char PearsScrollerDragOffsetKey;
static char PearsScrollerThumbingValueKey;
static char PearsScrollerThumbingProportionKey;
static char PearsScrollerKnobAlphaKey;
static char PearsScrollerTrackAlphaKey;
static char PearsScrollerOverlayStateKey;
static char PearsScrollerOverlayAnimationGenerationKey;
static char PearsScrollerRepeatTimerKey;
static char PearsScrollerRepeatPartKey;

@interface NSScroller ()
- (NSRect)_trackRect;
- (NSRect)_knobRect;
- (void)_setValue:(double)value sendAction:(BOOL)sendAction;
- (void)_setOverlayScrollerState:(unsigned long long)state
                  forceImmediately:(BOOL)immediately;
- (void)_stopTrackingRepeat;
- (void)_repeatTrackingAction;
- (void)_scheduleOverlayFadeOut;
@end

@interface NSObject (PearsScrollerAppearanceName)
- (NSString *)name;
- (id)effectiveAppearance;
@end

static double PearsScrollerClamp(double value, double minimum, double maximum,
                                 double fallback)
{
    if (!isfinite(value))
        value = fallback;
    return fmin(maximum, fmax(minimum, value));
}

@implementation NSScroller

+ (double)scrollerWidth
{
    return [self scrollerWidthForControlSize:0
                               scrollerStyle:[self preferredScrollerStyle]];
}

+ (double)scrollerWidthForControlSize:(unsigned long long)size
{
    return [self scrollerWidthForControlSize:size
                               scrollerStyle:[self preferredScrollerStyle]];
}

+ (double)scrollerWidthForControlSize:(unsigned long long)size
                         scrollerStyle:(NSScrollerStyle)style
{
    static const double legacyWidths[] = { 15.0, 11.0, 8.0, 15.0 };
    static const double overlayWidths[] = { 11.0, 9.0, 7.0, 11.0 };
    if (size >= sizeof(legacyWidths) / sizeof(legacyWidths[0]))
        size = 0;
    return style == NSScrollerStyleOverlay ? overlayWidths[size] :
                                             legacyWidths[size];
}

+ (NSScrollerStyle)preferredScrollerStyle
{
    return NSScrollerStyleOverlay;
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        sFlags.isHoriz = NSWidth(frame) > NSHeight(frame);
        sFlags.arrowsLoc = NSScrollerArrowsDefaultSetting;
        sFlags.partsUsable = NSAllScrollerParts;
        _curValue = 0.0;
        _percent = 0.0;
        _knobSize = 0.1;
        _sFlags2.controlSize = 0;
        _sFlags2.hitPart = NSScrollerNoPart;
        _sFlags2.style = NSScrollerStyleOverlay;
        _sFlags2.knobStyle = NSScrollerKnobStyleDefault;
        self.enabled = YES;
    }
    return self;
}

- (double)doubleValue { return _curValue; }
- (float)floatValue { return (float)_curValue; }
- (void)setDoubleValue:(double)value { [self _setValue:value sendAction:NO]; }
- (void)setFloatValue:(float)value { [self _setValue:(double)value sendAction:NO]; }

- (void)setFloatValue:(float)value knobProportion:(double)proportion
{
    [self _setValue:(double)value sendAction:NO];
    [self setKnobProportion:proportion];
}

- (void)_setValue:(double)value sendAction:(BOOL)sendAction
{
    double next = PearsScrollerClamp(value, 0.0, 1.0, 0.0);
    BOOL changed = fabs(_curValue - next) > 0.000001;
    _curValue = next;
    _percent = next;
    if (changed) {
        [self setNeedsDisplay:YES];
        if (sendAction && self.action != NULL)
            (void)[self sendAction:self.action to:self.target];
    }
}

- (void)_changeDoubleValueWithActionBy:(double)delta
{
    if (!isfinite(delta))
        return;
    [self _setValue:_curValue + delta sendAction:YES];
}

- (void)_decrementLine:(id)sender
{
    (void)sender;
    [self _setHitPart:NSScrollerDecrementLine];
    [self _changeDoubleValueWithActionBy:-0.05];
}

- (void)_incrementLine:(id)sender
{
    (void)sender;
    [self _setHitPart:NSScrollerIncrementLine];
    [self _changeDoubleValueWithActionBy:0.05];
}

- (void)_decrementPage:(id)sender
{
    (void)sender;
    [self _setHitPart:NSScrollerDecrementPage];
    [self _changeDoubleValueWithActionBy:-fmax(0.0, 1.0 - _knobSize)];
}

- (void)_incrementPage:(id)sender
{
    (void)sender;
    [self _setHitPart:NSScrollerIncrementPage];
    [self _changeDoubleValueWithActionBy:fmax(0.0, 1.0 - _knobSize)];
}

- (id)accessibilityValueAttribute
{
    return @(self.doubleValue);
}

- (id)accessibilityRoleAttribute
{
    return NSAccessibilityScrollBarRole;
}

- (void)accessibilitySetValueAttribute:(id)value
{
    if (![value isKindOfClass:[NSNumber class]])
        return;
    [self _setValue:[value doubleValue] sendAction:YES];
}

- (double)knobProportion { return _knobSize; }
- (void)setKnobProportion:(double)proportion
{
    double next = PearsScrollerClamp(proportion, 0.0, 1.0, 0.1);
    if (fabs(_knobSize - next) < 0.000001)
        return;
    _knobSize = next;
    [self setNeedsDisplay:YES];
}

- (double)overlayScrollerKnobAlpha
{
    NSNumber *alpha = objc_getAssociatedObject(self, &PearsScrollerKnobAlphaKey);
    return alpha != nil ? alpha.doubleValue :
        (self.scrollerStyle == NSScrollerStyleOverlay ? 0.0 : 1.0);
}

- (double)overlayScrollerTrackAlpha
{
    NSNumber *alpha = objc_getAssociatedObject(self, &PearsScrollerTrackAlphaKey);
    return alpha != nil ? alpha.doubleValue :
        (self.scrollerStyle == NSScrollerStyleOverlay ? 0.0 : 1.0);
}

- (void)setOverlayScrollerKnobAlpha:(double)alpha
{
    double next = PearsScrollerClamp(alpha, 0.0, 1.0, 0.0);
    if (fabs(self.overlayScrollerKnobAlpha - next) < 0.000001)
        return;
    objc_setAssociatedObject(self, &PearsScrollerKnobAlphaKey, @(next),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)setOverlayScrollerTrackAlpha:(double)alpha
{
    double next = PearsScrollerClamp(alpha, 0.0, 1.0, 0.0);
    if (fabs(self.overlayScrollerTrackAlpha - next) < 0.000001)
        return;
    objc_setAssociatedObject(self, &PearsScrollerTrackAlphaKey, @(next),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (unsigned long long)_overlayScrollerState
{
    NSNumber *state = objc_getAssociatedObject(self, &PearsScrollerOverlayStateKey);
    return state != nil ? state.unsignedLongLongValue : _sFlags2.overlayScrollerState;
}

- (void)_setOverlayScrollerState:(unsigned long long)state
                  forceImmediately:(BOOL)immediately
{
    state = state > 3 ? 0 : state;
    _sFlags2.overlayScrollerState = (unsigned int)state;
    objc_setAssociatedObject(self, &PearsScrollerOverlayStateKey, @(state),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    double alpha = state == 0 ? 0.0 : 1.0;
    if (immediately) {
        NSNumber *stored = objc_getAssociatedObject(
            self, &PearsScrollerOverlayAnimationGenerationKey);
        objc_setAssociatedObject(self, &PearsScrollerOverlayAnimationGenerationKey,
                                 @(stored.unsignedLongLongValue + 1),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [self setOverlayScrollerKnobAlpha:alpha];
        [self setOverlayScrollerTrackAlpha:alpha];
    } else {
        double startKnob = self.overlayScrollerKnobAlpha;
        double startTrack = self.overlayScrollerTrackAlpha;
        NSNumber *stored = objc_getAssociatedObject(
            self, &PearsScrollerOverlayAnimationGenerationKey);
        unsigned long long generation = stored.unsignedLongLongValue + 1;
        objc_setAssociatedObject(self, &PearsScrollerOverlayAnimationGenerationKey,
                                 @(generation), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        __weak NSScroller *weakScroller = self;
        for (NSUInteger step = 1; step <= 8; step++) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                         (int64_t)step * 16 * NSEC_PER_MSEC),
                           dispatch_get_main_queue(), ^{
                NSScroller *scroller = weakScroller;
                NSNumber *current = scroller == nil ? nil :
                    objc_getAssociatedObject(
                        scroller, &PearsScrollerOverlayAnimationGenerationKey);
                if (current.unsignedLongLongValue != generation)
                    return;
                double fraction = (double)step / 8.0;
                [scroller setOverlayScrollerKnobAlpha:
                    startKnob + (alpha - startKnob) * fraction];
                [scroller setOverlayScrollerTrackAlpha:
                    startTrack + (alpha - startTrack) * fraction];
            });
        }
    }
}

- (const unsigned long long *)_accessibilitySupportedPartCodes
{
    static const unsigned long long codes[] = {
        NSScrollerDecrementLine, NSScrollerIncrementLine,
        NSScrollerDecrementPage, NSScrollerIncrementPage,
        NSScrollerKnob, NSScrollerKnobSlot, 0
    };
    return codes;
}

- (BOOL)_accessibilityIsSupportedPartCode:(unsigned long long)code
{
    if (!self.isEnabled)
        return NO;
    const unsigned long long *supported = [self _accessibilitySupportedPartCodes];
    for (NSUInteger index = 0; supported[index] != 0; index++) {
        if (supported[index] == code)
            return !NSEqualRects([self rectForPart:(NSScrollerPart)code],
                                 NSZeroRect);
    }
    return NO;
}

- (id)_accessibilityUIElementForPartCode:(unsigned long long)code
{
    if (![self _accessibilityIsSupportedPartCode:code])
        return nil;
    NSString *label = nil;
    switch (code) {
    case NSScrollerDecrementLine: label = @"Decrease"; break;
    case NSScrollerIncrementLine: label = @"Increase"; break;
    case NSScrollerDecrementPage: label = @"Page backward"; break;
    case NSScrollerIncrementPage: label = @"Page forward"; break;
    case NSScrollerKnob: label = @"Scroll thumb"; break;
    case NSScrollerKnobSlot: label = @"Scroll track"; break;
    default: return nil;
    }
    NSRect frame = [self rectForPart:(NSScrollerPart)code];
    NSAccessibilityElement *element =
        [NSAccessibilityElement accessibilityElementWithRole:
            NSAccessibilityButtonRole frame:frame label:label parent:self];
    element.accessibilityValue = @(self.doubleValue);
    __weak NSScroller *weakScroller = self;
    element.accessibilityActionHandler = ^signed char(NSString *action) {
        NSScroller *scroller = weakScroller;
        if (scroller == nil)
            return NO;
        if (code == NSScrollerKnob) {
            if ([action isEqual:@"accessibilityPerformIncrement"])
                [scroller _incrementLine:scroller];
            else if ([action isEqual:@"accessibilityPerformDecrement"])
                [scroller _decrementLine:scroller];
            else
                return NO;
            return YES;
        }
        if (code == NSScrollerKnobSlot &&
            ([action isEqual:@"accessibilityPerformIncrement"] ||
             [action isEqual:@"accessibilityPerformDecrement"])) {
            if ([action isEqual:@"accessibilityPerformIncrement"])
                [scroller _incrementPage:scroller];
            else
                [scroller _decrementPage:scroller];
            return YES;
        }
        if ([action isEqual:@"accessibilityPerformPress"]) {
            switch (code) {
            case NSScrollerDecrementLine: [scroller _decrementLine:scroller]; break;
            case NSScrollerIncrementLine: [scroller _incrementLine:scroller]; break;
            case NSScrollerDecrementPage: [scroller _decrementPage:scroller]; break;
            case NSScrollerIncrementPage: [scroller _incrementPage:scroller]; break;
            default: return NO;
            }
            return YES;
        }
        return NO;
    };
    return element;
}

- (id)accessibilityChildrenAttribute
{
    NSMutableArray *children = [NSMutableArray array];
    const unsigned long long *codes = [self _accessibilitySupportedPartCodes];
    for (NSUInteger index = 0; codes[index] != 0; index++) {
        id child = [self _accessibilityUIElementForPartCode:codes[index]];
        if (child != nil)
            [children addObject:child];
    }
    return children;
}

- (double)_thumbingDoubleValue
{
    NSNumber *value = objc_getAssociatedObject(self, &PearsScrollerThumbingValueKey);
    return value != nil ? value.doubleValue : _curValue;
}

- (void)_setThumbingDoubleValue:(double)value
{
    double next = PearsScrollerClamp(value, 0.0, 1.0, _curValue);
    objc_setAssociatedObject(self, &PearsScrollerThumbingValueKey, @(next),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (double)_thumbingKnobProportion
{
    NSNumber *proportion = objc_getAssociatedObject(
        self, &PearsScrollerThumbingProportionKey);
    return proportion != nil ? proportion.doubleValue : _knobSize;
}

- (void)_setThumbingKnobProportion:(double)proportion
{
    double next = PearsScrollerClamp(proportion, 0.0, 1.0, _knobSize);
    objc_setAssociatedObject(self, &PearsScrollerThumbingProportionKey, @(next),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSScrollerStyle)scrollerStyle
{
    return _sFlags2.style ? NSScrollerStyleOverlay : NSScrollerStyleLegacy;
}

- (void)setScrollerStyle:(NSScrollerStyle)style
{
    if (style != NSScrollerStyleLegacy && style != NSScrollerStyleOverlay)
        return;
    _sFlags2.style = style == NSScrollerStyleOverlay;
    NSNumber *generation = objc_getAssociatedObject(
        self, &PearsScrollerOverlayAnimationGenerationKey);
    objc_setAssociatedObject(self, &PearsScrollerOverlayAnimationGenerationKey,
                             @(generation.unsignedLongLongValue + 1),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsScrollerKnobAlphaKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsScrollerTrackAlphaKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSScrollerKnobStyle)knobStyle
{
    return (NSScrollerKnobStyle)_sFlags2.knobStyle;
}

- (void)setKnobStyle:(NSScrollerKnobStyle)style
{
    if (style < NSScrollerKnobStyleDefault || style > NSScrollerKnobStyleLight)
        style = NSScrollerKnobStyleDefault;
    _sFlags2.knobStyle = (unsigned int)style;
    [self setNeedsDisplay:YES];
}

- (unsigned long long)controlSize { return _sFlags2.controlSize; }
- (void)setControlSize:(unsigned long long)size
{
    if (size > 3)
        size = 0;
    if (_sFlags2.controlSize == size)
        return;
    _sFlags2.controlSize = (unsigned int)size;
    [self setNeedsDisplay:YES];
}

- (NSScrollerArrowPosition)arrowsPosition
{
    return (NSScrollerArrowPosition)sFlags.arrowsLoc;
}

- (void)setArrowsPosition:(NSScrollerArrowPosition)position
{
    if (position > NSScrollerArrowsNone)
        position = NSScrollerArrowsDefaultSetting;
    sFlags.arrowsLoc = (unsigned int)position;
    [self setNeedsDisplay:YES];
}

- (BOOL)isHorizontal { return sFlags.isHoriz != 0; }
- (long long)_orientation { return sFlags.isHoriz ? 1 : 0; }
- (NSScrollerPart)_hitPart { return (NSScrollerPart)_sFlags2.hitPart; }
- (void)_setHitPart:(NSScrollerPart)part
{
    if (part > NSScrollerKnobSlot)
        part = NSScrollerNoPart;
    if (_sFlags2.hitPart == part)
        return;
    _sFlags2.hitPart = (unsigned int)part;
    [self setNeedsDisplay:YES];
}
- (signed char)_prefersFlushBottomAppearance
{
    return __prefersFlushBottomAppearance;
}
- (void)set_prefersFlushBottomAppearance:(signed char)appearance
{
    __prefersFlushBottomAppearance = appearance != 0;
    [self setNeedsDisplay:YES];
}

- (NSUsableScrollerParts)usableParts
{
    if (!self.isEnabled)
        return NSNoScrollerParts;
    return _knobSize >= 0.999 ? NSOnlyScrollerArrows : NSAllScrollerParts;
}

- (NSScrollerPart)hitPart
{
    return [self _hitPart];
}

- (NSRect)_trackRect
{
    NSRect track = self.bounds;
    if (self.scrollerStyle == NSScrollerStyleOverlay) {
        double thickness = fmin(NSWidth(track), NSHeight(track));
        double overlayWidth = [[self class]
            scrollerWidthForControlSize:self.controlSize
            scrollerStyle:NSScrollerStyleOverlay];
        double inset = fmax(0.0, (thickness - overlayWidth * 0.55) * 0.5);
        if (self.isHorizontal) {
            track.origin.y += inset;
            track.size.height = fmax(0.0, track.size.height - inset * 2.0);
        } else {
            track.origin.x += inset;
            track.size.width = fmax(0.0, track.size.width - inset * 2.0);
        }
        return track;
    }
    if (self.arrowsPosition == NSScrollerArrowsNone)
        return track;
    double length = self.isHorizontal ? NSWidth(track) : NSHeight(track);
    double cross = self.isHorizontal ? NSHeight(track) : NSWidth(track);
    double arrowLength = fmin(cross, length * 0.2);
    if (self.arrowsPosition == NSScrollerArrowsMaxEnd) {
        if (self.isHorizontal)
            track.size.width = fmax(0.0, track.size.width - arrowLength * 2.0);
        else
            track.size.height = fmax(0.0, track.size.height - arrowLength * 2.0);
    } else {
        if (self.isHorizontal) {
            track.origin.x += arrowLength * 2.0;
            track.size.width = fmax(0.0, track.size.width - arrowLength * 2.0);
        } else {
            track.origin.y += arrowLength * 2.0;
            track.size.height = fmax(0.0, track.size.height - arrowLength * 2.0);
        }
    }
    return track;
}

- (NSRect)_knobRect
{
    NSRect track = [self _trackRect];
    double length = self.isHorizontal ? NSWidth(track) : NSHeight(track);
    double minimum = self.scrollerStyle == NSScrollerStyleOverlay ?
                     fmin(26.0, length) : fmin(18.0, length);
    double knobLength = fmin(length, fmax(minimum, length * _knobSize));
    double origin = (length - knobLength) * _percent;
    if (self.isHorizontal) {
        track.origin.x += origin;
        track.size.width = knobLength;
    } else {
        track.origin.y += origin;
        track.size.height = knobLength;
    }
    return track;
}

- (NSRect)rectForPart:(NSScrollerPart)part
{
    NSRect bounds = self.bounds;
    NSRect track = [self _trackRect];
    NSRect knob = [self _knobRect];
    if (part == NSScrollerKnob && self.usableParts == NSAllScrollerParts)
        return knob;
    if (part == NSScrollerKnobSlot)
        return track;
    if (part == NSScrollerIncrementLine || part == NSScrollerDecrementLine) {
        if (self.scrollerStyle == NSScrollerStyleOverlay ||
            self.arrowsPosition == NSScrollerArrowsNone)
            return NSZeroRect;
        double length = self.isHorizontal ? NSWidth(bounds) : NSHeight(bounds);
        double cross = self.isHorizontal ? NSHeight(bounds) : NSWidth(bounds);
        double arrowLength = fmin(cross, length * 0.2);
        if (!isfinite(arrowLength) || arrowLength <= 0.0)
            return NSZeroRect;
        BOOL atLowEnd = (part == NSScrollerDecrementLine) ==
                        (self.arrowsPosition == NSScrollerArrowsMaxEnd);
        NSRect arrow = bounds;
        if (self.isHorizontal) {
            arrow.size.width = arrowLength;
            arrow.origin.x = atLowEnd ? NSMinX(bounds) :
                                        NSMaxX(bounds) - arrowLength;
        } else {
            arrow.size.height = arrowLength;
            arrow.origin.y = atLowEnd ? NSMinY(bounds) :
                                        NSMaxY(bounds) - arrowLength;
        }
        return arrow;
    }
    if (part == NSScrollerDecrementPage || part == NSScrollerIncrementPage) {
        if (self.usableParts != NSAllScrollerParts)
            return NSZeroRect;
        NSRect page = track;
        if (self.isHorizontal) {
            if (part == NSScrollerDecrementPage) {
                page.size.width = fmax(0.0, NSMinX(knob) - NSMinX(track));
            } else {
                page.origin.x = NSMaxX(knob);
                page.size.width = fmax(0.0, NSMaxX(track) - NSMaxX(knob));
            }
        } else if (part == NSScrollerDecrementPage) {
            page.size.height = fmax(0.0, NSMinY(knob) - NSMinY(track));
        } else {
            page.origin.y = NSMaxY(knob);
            page.size.height = fmax(0.0, NSMaxY(track) - NSMaxY(knob));
        }
        if (!isfinite(page.size.width) || !isfinite(page.size.height) ||
            page.size.width <= 0.0 || page.size.height <= 0.0)
            return NSZeroRect;
        return page;
    }
    return NSZeroRect;
}

- (NSScrollerPart)testPart:(NSPoint)point
{
    if (!self.isEnabled || !isfinite(point.x) || !isfinite(point.y) ||
        !NSPointInRect(point, self.bounds))
        return NSScrollerNoPart;
    NSUsableScrollerParts usable = self.usableParts;
    NSScrollerPart parts[5];
    NSUInteger count = 0;
    if (usable == NSAllScrollerParts)
        parts[count++] = NSScrollerKnob;
    if (usable != NSNoScrollerParts) {
        parts[count++] = NSScrollerDecrementLine;
        parts[count++] = NSScrollerIncrementLine;
    }
    if (usable == NSAllScrollerParts) {
        parts[count++] = NSScrollerDecrementPage;
        parts[count++] = NSScrollerIncrementPage;
    }
    for (NSUInteger index = 0; index < count; index++) {
        NSScrollerPart part = parts[index];
        NSRect hitRect = [self rectForPart:part];
        if (part == NSScrollerKnob && self.scrollerStyle == NSScrollerStyleOverlay) {
            NSRect bounds = self.bounds;
            if (self.isHorizontal) {
                hitRect.origin.y = NSMinY(bounds);
                hitRect.size.height = NSHeight(bounds);
            } else {
                hitRect.origin.x = NSMinX(bounds);
                hitRect.size.width = NSWidth(bounds);
            }
        }
        if (NSPointInRect(point, hitRect))
            return part;
    }
    // Tahoe reports the knob slot as decrement/increment page regions even
    // when no knob can be dragged (for example, a fully visible document).
    return NSScrollerNoPart;
}

- (void)drawKnob
{
    if (self.scrollerStyle == NSScrollerStyleOverlay &&
        self.overlayScrollerKnobAlpha <= 0.0)
        return;
    NSRect knob = [self _knobRect];
    BOOL darkAppearance = NO;
    id appearance = [self effectiveAppearance];
    if ([appearance respondsToSelector:@selector(name)]) {
        NSString *name = [appearance name];
        darkAppearance = [name rangeOfString:@"Dark"].location != NSNotFound ||
                         [name rangeOfString:@"VibrantDark"].location != NSNotFound;
    }
    BOOL highlighted = self.hitPart == NSScrollerKnob;
    double white = self.knobStyle == NSScrollerKnobStyleLight ? 0.85 :
                   self.knobStyle == NSScrollerKnobStyleDark ? 0.25 :
                   (darkAppearance ? 0.68 : 0.42);
    double alpha = self.scrollerStyle == NSScrollerStyleOverlay ?
                   self.overlayScrollerKnobAlpha : (highlighted ? 1.0 : 0.85);
    if (highlighted && self.knobStyle == NSScrollerKnobStyleDefault)
        white = darkAppearance ? 0.82 : 0.30;
    [[NSColor colorWithCalibratedWhite:white alpha:alpha] setFill];
    NSRectFill(knob);
}

- (void)drawParts
{
    NSRect track = [self _trackRect];
    if (self.scrollerStyle == NSScrollerStyleLegacy) {
        BOOL darkAppearance = NO;
        id appearance = [self effectiveAppearance];
        if ([appearance respondsToSelector:@selector(name)])
            darkAppearance = [[appearance name] rangeOfString:@"Dark"].location != NSNotFound;
        [[NSColor colorWithCalibratedWhite:(darkAppearance ? 0.18 : 0.82)
                                      alpha:1.0] setFill];
        NSRectFill(track);
    } else if (self.overlayScrollerTrackAlpha > 0.0) {
        [[NSColor colorWithCalibratedWhite:0.15
                                     alpha:self.overlayScrollerTrackAlpha * 0.12] setFill];
        NSRectFill(track);
    }
    if (self.scrollerStyle == NSScrollerStyleLegacy) {
        NSScrollerPart part = self.hitPart;
        if (part == NSScrollerDecrementPage || part == NSScrollerIncrementPage) {
            NSRect highlightedPart = [self rectForPart:part];
            [[NSColor colorWithCalibratedWhite:0.55 alpha:0.35] setFill];
            NSRectFill(highlightedPart);
        }
        if (self.arrowsPosition != NSScrollerArrowsNone) {
            NSScrollerPart arrowParts[] = {
                NSScrollerDecrementLine, NSScrollerIncrementLine
            };
            for (NSUInteger index = 0; index < 2; index++) {
                NSScrollerPart arrowPart = arrowParts[index];
                NSRect arrow = [self rectForPart:arrowPart];
                if (NSWidth(arrow) <= 0.0 || NSHeight(arrow) <= 0.0)
                    continue;
                double centerX = NSMidX(arrow);
                double centerY = NSMidY(arrow);
                double radius = fmin(NSWidth(arrow), NSHeight(arrow)) * 0.22;
                BOOL pointsTowardLowEnd =
                    (arrowPart == NSScrollerDecrementLine) ==
                    (self.arrowsPosition == NSScrollerArrowsMaxEnd);
                NSBezierPath *triangle = [NSBezierPath bezierPath];
                if (self.isHorizontal) {
                    double direction = pointsTowardLowEnd ? -1.0 : 1.0;
                    [triangle moveToPoint:NSMakePoint(centerX + direction * radius,
                                                       centerY)];
                    [triangle lineToPoint:NSMakePoint(centerX - direction * radius,
                                                       centerY + radius)];
                    [triangle lineToPoint:NSMakePoint(centerX - direction * radius,
                                                       centerY - radius)];
                } else {
                    double direction = pointsTowardLowEnd ? -1.0 : 1.0;
                    [triangle moveToPoint:NSMakePoint(centerX,
                                                       centerY + direction * radius)];
                    [triangle lineToPoint:NSMakePoint(centerX + radius,
                                                       centerY - direction * radius)];
                    [triangle lineToPoint:NSMakePoint(centerX - radius,
                                                       centerY - direction * radius)];
                }
                [triangle closePath];
                [[NSColor colorWithCalibratedWhite:0.35 alpha:1.0] setFill];
                [triangle fill];
            }
        }
    }
    [self drawKnob];
}

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    [self drawParts];
}

- (void)mouseDown:(NSEvent *)event
{
    [self _stopTrackingRepeat];
    if (event == nil || !self.isEnabled ||
        !isfinite(NSWidth(self.bounds)) || !isfinite(NSHeight(self.bounds)) ||
        NSWidth(self.bounds) <= 0.0 || NSHeight(self.bounds) <= 0.0) {
        [self _stopTrackingRepeat];
        [self _setHitPart:NSScrollerNoPart];
        return;
    }
    if (self.scrollerStyle == NSScrollerStyleOverlay)
        [self _setOverlayScrollerState:2 forceImmediately:YES];
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSScrollerPart part = [self testPart:point];
    [self _setHitPart:part];
    if (part == NSScrollerNoPart)
        return;
    if (part == NSScrollerKnob) {
        NSRect knob = [self _knobRect];
        double offset = self.isHorizontal ? point.x - NSMinX(knob) :
                                            point.y - NSMinY(knob);
        objc_setAssociatedObject(self, &PearsScrollerDragOffsetKey, @(offset),
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        sFlags.thumbing = 1;
        [self _setThumbingDoubleValue:_curValue];
        [self _setThumbingKnobProportion:_knobSize];
        return;
    }

    // A page advances by the amount of document content represented outside
    // the visible knob.  Using the knob size here made paging slower as the
    // viewport became smaller, the opposite of the expected scrollbar model.
    switch (part) {
    case NSScrollerIncrementLine:
        [self _incrementLine:self];
        break;
    case NSScrollerDecrementLine:
        [self _decrementLine:self];
        break;
    case NSScrollerIncrementPage:
        [self _incrementPage:self];
        break;
    case NSScrollerDecrementPage:
        [self _decrementPage:self];
        break;
    default:
        break;
    }
    objc_setAssociatedObject(self, &PearsScrollerRepeatPartKey, @(part),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER,
        0, 0, dispatch_get_main_queue());
    if (timer != nil) {
        __weak NSScroller *weakScroller = self;
        dispatch_source_set_timer(timer,
            dispatch_time(DISPATCH_TIME_NOW, 350 * NSEC_PER_MSEC),
            60 * NSEC_PER_MSEC, 10 * NSEC_PER_MSEC);
        dispatch_source_set_event_handler(timer, ^{
            NSScroller *scroller = weakScroller;
            if (scroller != nil)
                [scroller _repeatTrackingAction];
        });
        objc_setAssociatedObject(self, &PearsScrollerRepeatTimerKey, timer,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        dispatch_resume(timer);
    }
}

- (void)mouseEntered:(NSEvent *)event
{
    if (event == nil || !self.isEnabled)
        return;
    if (self.scrollerStyle == NSScrollerStyleOverlay)
        [self _setOverlayScrollerState:1 forceImmediately:NO];
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    [self _setHitPart:[self testPart:point]];
    if (self.scrollerStyle == NSScrollerStyleOverlay)
        [self _scheduleOverlayFadeOut];
}

- (void)mouseMoved:(NSEvent *)event
{
    if (event == nil || !self.isEnabled)
        return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSScrollerPart part = [self testPart:point];
    if (!sFlags.thumbing &&
        objc_getAssociatedObject(self, &PearsScrollerRepeatTimerKey) == nil)
        [self _setHitPart:part];
    if (part != NSScrollerNoPart && self.scrollerStyle == NSScrollerStyleOverlay)
        [self _scheduleOverlayFadeOut];
}

- (void)mouseExited:(NSEvent *)event
{
    (void)event;
    if (!sFlags.thumbing &&
        objc_getAssociatedObject(self, &PearsScrollerRepeatTimerKey) == nil)
        [self _setHitPart:NSScrollerNoPart];
    if (self.scrollerStyle == NSScrollerStyleOverlay && !sFlags.thumbing)
        [self _scheduleOverlayFadeOut];
}

- (void)_stopTrackingRepeat
{
    dispatch_source_t timer =
        objc_getAssociatedObject(self, &PearsScrollerRepeatTimerKey);
    if (timer != nil) {
        dispatch_source_cancel(timer);
        objc_setAssociatedObject(self, &PearsScrollerRepeatTimerKey, nil,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    objc_setAssociatedObject(self, &PearsScrollerRepeatPartKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)_repeatTrackingAction
{
    NSNumber *stored = objc_getAssociatedObject(self, &PearsScrollerRepeatPartKey);
    NSScrollerPart part = (NSScrollerPart)stored.unsignedLongLongValue;
    if (!self.isEnabled || part != self.hitPart)
        return;
    switch (part) {
    case NSScrollerIncrementLine: [self _incrementLine:self]; break;
    case NSScrollerDecrementLine: [self _decrementLine:self]; break;
    case NSScrollerIncrementPage: [self _incrementPage:self]; break;
    case NSScrollerDecrementPage: [self _decrementPage:self]; break;
    default: [self _stopTrackingRepeat]; break;
    }
}

- (void)mouseDragged:(NSEvent *)event
{
    if (event == nil) {
        [self _stopTrackingRepeat];
        return;
    }
    if (objc_getAssociatedObject(self, &PearsScrollerRepeatTimerKey) != nil) {
        NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
        NSNumber *stored = objc_getAssociatedObject(self, &PearsScrollerRepeatPartKey);
        if ([self testPart:point] != stored.unsignedLongLongValue)
            [self _stopTrackingRepeat];
        return;
    }
    if (!sFlags.thumbing)
        return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    if (!isfinite(point.x) || !isfinite(point.y)) {
        [self cancelOperation:nil];
        return;
    }
    NSRect track = [self _trackRect];
    NSRect knob = [self _knobRect];
    double trackLength = self.isHorizontal ? NSWidth(track) : NSHeight(track);
    double knobLength = self.isHorizontal ? NSWidth(knob) : NSHeight(knob);
    double travel = fmax(0.0, trackLength - knobLength);
    if (travel <= 0.0)
        return;
    NSNumber *offsetValue = objc_getAssociatedObject(self,
                                                       &PearsScrollerDragOffsetKey);
    double offset = offsetValue.doubleValue;
    double pointAlongTrack = self.isHorizontal ? point.x - NSMinX(track) :
                                                 point.y - NSMinY(track);
    double next = PearsScrollerClamp((pointAlongTrack - offset) / travel,
                                      0.0, 1.0, _curValue);
    [self _setThumbingDoubleValue:next];
    [self _setValue:next sendAction:YES];
}

- (void)mouseUp:(NSEvent *)event
{
    (void)event;
    [self _stopTrackingRepeat];
    sFlags.thumbing = 0;
    objc_setAssociatedObject(self, &PearsScrollerThumbingValueKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsScrollerThumbingProportionKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _setHitPart:NSScrollerNoPart];
    if (self.scrollerStyle == NSScrollerStyleOverlay) {
        [self _scheduleOverlayFadeOut];
    }
    objc_setAssociatedObject(self, &PearsScrollerDragOffsetKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (void)_scheduleOverlayFadeOut
{
    [self _setOverlayScrollerState:1 forceImmediately:NO];
    NSNumber *stored = objc_getAssociatedObject(
        self, &PearsScrollerOverlayAnimationGenerationKey);
    unsigned long long generation = stored.unsignedLongLongValue;
    __weak NSScroller *weakScroller = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                 (int64_t)1200 * NSEC_PER_MSEC),
                   dispatch_get_main_queue(), ^{
        NSScroller *scroller = weakScroller;
        NSNumber *current = scroller == nil ? nil :
            objc_getAssociatedObject(
                scroller, &PearsScrollerOverlayAnimationGenerationKey);
        if (scroller != nil && current.unsignedLongLongValue == generation &&
            !scroller->sFlags.thumbing &&
            objc_getAssociatedObject(scroller, &PearsScrollerRepeatTimerKey) == nil)
            [scroller _setOverlayScrollerState:0 forceImmediately:NO];
    });
}

- (void)cancelOperation:(id)sender
{
    (void)sender;
    [self _stopTrackingRepeat];
    sFlags.thumbing = 0;
    objc_setAssociatedObject(self, &PearsScrollerThumbingValueKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsScrollerThumbingProportionKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsScrollerDragOffsetKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self _setHitPart:NSScrollerNoPart];
}

- (void)keyDown:(NSEvent *)event
{
    if (event == nil || !self.isEnabled) {
        [super keyDown:event];
        return;
    }
    unsigned short keyCode = event.keyCode;
    BOOL decrement = NO;
    BOOL increment = NO;
    BOOL page = NO;
    if (self.isHorizontal) {
        decrement = keyCode == 123;
        increment = keyCode == 124;
    } else {
        decrement = keyCode == 126;
        increment = keyCode == 125;
    }
    if (keyCode == 116 || keyCode == 121) {
        page = YES;
        decrement = keyCode == 116;
        increment = keyCode == 121;
    }
    if (decrement) {
        if (page)
            [self _decrementPage:self];
        else
            [self _decrementLine:self];
        return;
    }
    if (increment) {
        if (page)
            [self _incrementPage:self];
        else
            [self _incrementLine:self];
        return;
    }
    [super keyDown:event];
}

@end
