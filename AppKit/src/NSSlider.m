// SPDX-License-Identifier: MIT
#import <AppKit/NSSlider.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <CoreGraphics/CGContext.h>
#include <math.h>

static char PearsSliderStorageKey;
static char PearsSliderTrackingKey;
static char PearsSliderDragOffsetKey;

static BOOL PearsSliderDrawFromProvider(id object, NSRect frame, id view)
{
    SEL accessors[] = {
        sel_registerName("_visualProvider"), sel_registerName("visualProvider"),
        sel_registerName("_sliderVisualProvider"), sel_registerName("sliderVisualProvider")
    };
    for (NSUInteger index = 0; object != nil &&
         index < sizeof(accessors) / sizeof(accessors[0]); index++) {
        SEL accessor = accessors[index];
        Method getter = class_getInstanceMethod(object_getClass(object), accessor);
        if (getter == NULL || method_getNumberOfArguments(getter) != 2) continue;
        id provider = ((id (*)(id, SEL))objc_msgSend)(object, accessor);
        if (provider == nil || provider == object) continue;
        SEL draws[] = { @selector(drawWithFrame:inView:),
                        @selector(drawRect:inView:) };
        for (NSUInteger drawIndex = 0;
             drawIndex < sizeof(draws) / sizeof(draws[0]); drawIndex++) {
            Method drawing = class_getInstanceMethod(object_getClass(provider),
                                                       draws[drawIndex]);
            if (drawing == NULL || method_getNumberOfArguments(drawing) != 4)
                continue;
            ((void (*)(id, SEL, NSRect, id))objc_msgSend)(
                provider, draws[drawIndex], frame, view);
            return YES;
        }
    }
    return NO;
}

@interface NSDate : NSObject
+ (NSDate *)distantFuture;
@end

static NSRect PearsSliderTrackRect(NSSlider *slider, double knob, double *travel)
{
    NSRect bounds = slider.bounds;
    double width = fmax(0.0, bounds.size.width);
    double height = fmax(0.0, bounds.size.height);
    knob = fmin(knob, fmin(width, height));
    static const double trackThicknesses[] = { 4.0, 3.0, 2.0 };
    NSUInteger size = slider.controlSize < 3 ? (NSUInteger)slider.controlSize : 0;
    double requestedThickness = trackThicknesses[size];
    if (slider.isVertical) {
        double thick = fmin(requestedThickness, width);
        if (travel != NULL)
            *travel = fmax(0.0, height - knob);
        return NSMakeRect(bounds.origin.x + (width - thick) * 0.5,
                          bounds.origin.y + knob * 0.5,
                          thick, fmax(0.0, height - knob));
    }
    double thick = fmin(requestedThickness, height);
    if (travel != NULL)
        *travel = fmax(0.0, width - knob);
    return NSMakeRect(bounds.origin.x + knob * 0.5,
                      bounds.origin.y + (height - thick) * 0.5,
                      fmax(0.0, width - knob), thick);
}

static double PearsSliderDisplayFraction(NSSlider *slider, double fraction)
{
    if (slider.isVertical)
        return [slider isFlipped] ? 1.0 - fraction : fraction;
    return slider.userInterfaceLayoutDirection == 1 ? 1.0 - fraction : fraction;
}

static double PearsSliderFractionAtPoint(NSSlider *slider, NSPoint point)
{
    double travel = 0.0;
    (void)PearsSliderTrackRect(slider, slider.knobThickness, &travel);
    if (travel <= 0.0)
        return 0.0;
    NSRect bounds = slider.bounds;
    double coordinate = slider.isVertical ? point.y - bounds.origin.y :
                                            point.x - bounds.origin.x;
    double fraction = (coordinate - slider.knobThickness * 0.5) / travel;
    fraction = slider.isVertical && [slider isFlipped] ? 1.0 - fraction :
        (!slider.isVertical && slider.userInterfaceLayoutDirection == 1 ?
            1.0 - fraction : fraction);
    if (fraction < 0.0)
        return 0.0;
    if (fraction > 1.0)
        return 1.0;
    return fraction;
}

static double PearsSliderValueAtPoint(NSSlider *slider, NSPoint point)
{
    double minimum = slider.minimumValue;
    double maximum = slider.maximumValue;
    if (!isfinite(minimum) || !isfinite(maximum) || maximum <= minimum)
        return minimum;
    double fraction = PearsSliderFractionAtPoint(slider, point);
    return minimum * (1.0 - fraction) + maximum * fraction;
}

static NSMutableDictionary *PearsSliderStorage(NSSlider *slider, BOOL create)
{
    NSMutableDictionary *storage = objc_getAssociatedObject(slider, &PearsSliderStorageKey);
    if (storage == nil && create) {
        storage = [NSMutableDictionary dictionary];
        objc_setAssociatedObject(slider, &PearsSliderStorageKey, storage,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return storage;
}

@implementation NSSlider

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    return self;
}

- (id)delegate
{
    return _delegate;
}

- (void)setDelegate:(id)delegate
{
    _delegate = delegate;
}

- (double)value
{
    return [PearsSliderStorage(self, NO)[@"value"] doubleValue];
}

- (void)setValue:(double)value
{
    if (!isfinite(value))
        return;
    double minimum = self.minimumValue;
    double maximum = self.maximumValue;
    if (isfinite(minimum) && isfinite(maximum) && minimum > maximum)
        maximum = minimum;
    if (value < minimum)
        value = minimum;
    if (isfinite(maximum) && value > maximum)
        value = maximum;
    if ([PearsSliderStorage(self, NO)[@"allowsTickMarkValuesOnly"] boolValue])
        value = [self closestTickMarkValueToValue:value];
    NSMutableDictionary *storage = PearsSliderStorage(self, YES);
    id previous = storage[@"value"];
    if (previous != nil && [previous doubleValue] == value)
        return;
    storage[@"value"] = @(value);
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(setDoubleValue:)])
        [cell setDoubleValue:value];
    else if ([cell respondsToSelector:@selector(setFloatValue:)])
        [cell setFloatValue:(float)value];
    [self setNeedsDisplay:YES];
}

- (void)mouseDown:(NSEvent *)event
{
    if (!self.isEnabled || event == nil)
        return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    double initial = self.value;
    double knob = self.knobThickness;
    double travel = 0.0;
    (void)PearsSliderTrackRect(self, knob, &travel);
    double coordinate = self.isVertical ? point.y - self.bounds.origin.y :
                                          point.x - self.bounds.origin.x;
    double fraction = 0.0;
    double range = self.maximumValue - self.minimumValue;
    if (isfinite(range) && range > 0.0)
        fraction = (initial - self.minimumValue) / range;
    if (self.isVertical && [self isFlipped])
        fraction = 1.0 - fraction;
    if (!self.isVertical && self.userInterfaceLayoutDirection == 1)
        fraction = 1.0 - fraction;
    double knobStart = fraction * travel;
    BOOL onKnob = coordinate >= knobStart && coordinate <= knobStart + knob;
    double next = onKnob ? initial : PearsSliderValueAtPoint(self, point);
    if (!onKnob && (event.modifierFlags & NSEventModifierFlagCommand)) {
        next = PearsSliderValueAtPoint(self, point);
    } else if (!onKnob) {
        double step = self.altIncrementValue;
        if ((event.modifierFlags & NSEventModifierFlagOption) &&
            step > 0.0 && isfinite(step))
            next = initial + copysign(step, next - initial);
    }
    objc_setAssociatedObject(self, &PearsSliderTrackingKey, @(onKnob),
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    double cursorCoordinate = self.isVertical ? point.y - self.bounds.origin.y :
                                               point.x - self.bounds.origin.x;
    objc_setAssociatedObject(self, &PearsSliderDragOffsetKey,
        @(onKnob ? cursorCoordinate - (knobStart + knob * 0.5) : 0.0),
        OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    self.value = next;
    BOOL changed = self.value != initial;
    BOOL continuous = self.isContinuous;
    if (changed && continuous && self.action != NULL)
        [self sendAction:self.action to:self.target];
    while (YES) {
        NSEvent *nextEvent = [NSApp nextEventMatchingMask:
            ((1ULL << NSEventTypeLeftMouseDragged) | (1ULL << NSEventTypeLeftMouseUp))
            untilDate:[NSDate distantFuture] inMode:@"NSDefaultRunLoopMode" dequeue:YES];
        if (nextEvent == nil || nextEvent.type == NSEventTypeLeftMouseUp) break;
        NSPoint drag = [self convertPoint:nextEvent.locationInWindow fromView:nil];
        double dragOffset =
            [objc_getAssociatedObject(self, &PearsSliderDragOffsetKey) doubleValue];
        NSPoint adjustedPoint = drag;
        if (self.isVertical)
            adjustedPoint.y -= dragOffset;
        else
            adjustedPoint.x -= dragOffset;
        double value = PearsSliderValueAtPoint(self, adjustedPoint);
        if ((nextEvent.modifierFlags & NSEventModifierFlagOption) &&
            ![objc_getAssociatedObject(self, &PearsSliderTrackingKey) boolValue]) {
            double step = self.altIncrementValue;
            if (step > 0.0 && isfinite(step))
                value = self.value + copysign(step, value - self.value);
        }
        double oldValue = self.value;
        self.value = value;
        if (continuous && self.value != oldValue && self.action != NULL)
            [self sendAction:self.action to:self.target];
    }
    if (!continuous && self.value != initial && self.action != NULL)
        [self sendAction:self.action to:self.target];
    objc_setAssociatedObject(self, &PearsSliderTrackingKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(self, &PearsSliderDragOffsetKey, nil,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

- (long long)numberOfTickMarks
{
    id count = PearsSliderStorage(self, NO)[@"numberOfTickMarks"];
    return count == nil ? 0 : [count longLongValue];
}

- (void)setNumberOfTickMarks:(long long)count
{
    if (count < 0)
        count = 0;
    PearsSliderStorage(self, YES)[@"numberOfTickMarks"] = @(count);
    if (self.allowsTickMarkValuesOnly)
        self.value = self.value;
    [self setNeedsDisplay:YES];
}

- (unsigned long long)tickMarkPosition
{
    return [PearsSliderStorage(self, NO)[@"tickMarkPosition"] unsignedLongLongValue];
}

- (void)setTickMarkPosition:(unsigned long long)position
{
    PearsSliderStorage(self, YES)[@"tickMarkPosition"] = @(position);
    [self setNeedsDisplay:YES];
}

- (BOOL)allowsTickMarkValuesOnly
{
    return [PearsSliderStorage(self, NO)[@"allowsTickMarkValuesOnly"] boolValue];
}

- (void)setAllowsTickMarkValuesOnly:(BOOL)only
{
    PearsSliderStorage(self, YES)[@"allowsTickMarkValuesOnly"] = @(only);
    if (only)
        self.value = self.value;
}

- (double)normalizedTickMarkValueAtIndex:(long long)index
{
    long long count = self.numberOfTickMarks;
    if (index < 0 || index >= count)
        return NAN;
    if (count <= 1)
        return 0.0;
    return (double)index / (double)(count - 1);
}

- (double)tickMarkValueAtIndex:(long long)index
{
    double normalized = [self normalizedTickMarkValueAtIndex:index];
    if (!isfinite(normalized))
        return NAN;
    double minimum = self.minimumValue;
    double maximum = self.maximumValue;
    if (!isfinite(minimum) || !isfinite(maximum))
        return NAN;
    return minimum + normalized * (maximum - minimum);
}

- (double)closestTickMarkValueToValue:(double)value
{
    long long count = self.numberOfTickMarks;
    if (count <= 0 || !isfinite(value))
        return value;
    double closest = [self tickMarkValueAtIndex:0];
    if (!isfinite(closest))
        return value;
    double distance = fabs(value - closest);
    for (long long index = 1; index < count; index++) {
        double candidate = [self tickMarkValueAtIndex:index];
        double candidateDistance = fabs(value - candidate);
        if (candidateDistance < distance) {
            closest = candidate;
            distance = candidateDistance;
        }
    }
    return closest;
}

- (NSRect)rectOfTickMarkAtIndex:(long long)index
{
    if (index < 0 || index >= self.numberOfTickMarks)
        return NSZeroRect;

    NSRect bounds = self.bounds;
    double thickness = self.knobThickness;
    if (!isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) ||
        !isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0)
        return NSZeroRect;

    double fraction = [self normalizedTickMarkValueAtIndex:index];
    if (!isfinite(fraction))
        return NSZeroRect;
    double markSize = self.controlSize == 2 ? 1.0 : 2.0;
    NSRect track = PearsSliderTrackRect(self, thickness, NULL);
    if (self.isVertical) {
        double trackX = track.origin.x;
        double displayFraction = PearsSliderDisplayFraction(self, fraction);
        double centerY = bounds.origin.y +
            displayFraction * fmax(0.0, bounds.size.height - thickness) +
            thickness * 0.5;
        unsigned long long position = self.tickMarkPosition;
        double x = position == 0 ? trackX - markSize :
                   position == 1 ? NSMaxX(track) : trackX - markSize;
        return NSMakeRect(x, centerY - markSize * 0.5, markSize, markSize);
    }

    double trackY = track.origin.y;
    double displayFraction = PearsSliderDisplayFraction(self, fraction);
    double centerX = bounds.origin.x +
        displayFraction * fmax(0.0, bounds.size.width - thickness) +
        thickness * 0.5;
    unsigned long long position = self.tickMarkPosition;
    double y = position == 0 ? trackY - markSize :
               position == 1 ? NSMaxY(track) : trackY - markSize;
    return NSMakeRect(centerX - markSize * 0.5, y, markSize, markSize);
}

- (long long)indexOfTickMarkAtPoint:(NSPoint)point
{
    long long count = self.numberOfTickMarks;
    if (count <= 0 || !isfinite(point.x) || !isfinite(point.y))
        return -1;

    long long nearestIndex = -1;
    double nearestDistance = INFINITY;
    for (long long index = 0; index < count; index++) {
        NSRect mark = [self rectOfTickMarkAtIndex:index];
        if (point.x >= mark.origin.x && point.x <= mark.origin.x + mark.size.width &&
            point.y >= mark.origin.y && point.y <= mark.origin.y + mark.size.height)
            return index;
        double dx = point.x - (mark.origin.x + mark.size.width * 0.5);
        double dy = point.y - (mark.origin.y + mark.size.height * 0.5);
        double distance = dx * dx + dy * dy;
        if (distance < nearestDistance) {
            nearestDistance = distance;
            nearestIndex = index;
        }
    }
    // A small hit slop keeps point queries practical without claiming arbitrary
    // distant points are on a tick mark.
    return nearestDistance <= 16.0 ? nearestIndex : -1;
}

- (double)minimumValue
{
    return [PearsSliderStorage(self, NO)[@"minimumValue"] doubleValue];
}

- (void)setMinimumValue:(double)value
{
    if (!isfinite(value))
        return;
    double oldMinimum = self.minimumValue;
    double oldMaximum = self.maximumValue;
    double oldValue = self.value;
    if (value > self.maximumValue)
        self.maximumValue = value;
    PearsSliderStorage(self, YES)[@"minimumValue"] = @(value);
    if (self.value < value)
        self.value = value;
    if (oldMinimum != self.minimumValue || oldMaximum != self.maximumValue ||
        oldValue != self.value)
        [self setNeedsDisplay:YES];
}

- (double)maximumValue
{
    // Keep the range useful even before callers explicitly configure it.
    id value = PearsSliderStorage(self, NO)[@"maximumValue"];
    return value == nil ? 1.0 : [value doubleValue];
}

- (void)setMaximumValue:(double)value
{
    if (!isfinite(value))
        return;
    double oldMinimum = self.minimumValue;
    double oldMaximum = self.maximumValue;
    double oldValue = self.value;
    if (value < self.minimumValue)
        self.minimumValue = value;
    PearsSliderStorage(self, YES)[@"maximumValue"] = @(value);
    if (self.value > value)
        self.value = value;
    if (oldMinimum != self.minimumValue || oldMaximum != self.maximumValue ||
        oldValue != self.value)
        [self setNeedsDisplay:YES];
}

- (double)minValue
{
    return self.minimumValue;
}

- (void)setMinValue:(double)value
{
    self.minimumValue = value;
}

- (double)maxValue
{
    return self.maximumValue;
}

- (void)setMaxValue:(double)value
{
    self.maximumValue = value;
}

- (double)incrementValue
{
    id value = PearsSliderStorage(self, NO)[@"incrementValue"];
    return value == nil ? 0.0 : [value doubleValue];
}

- (void)setIncrementValue:(double)value
{
    // A non-positive or non-finite primary step disables it; accessibility
    // actions may then fall back to a valid alternate step.
    if (!isfinite(value) || value <= 0.0)
        value = 0.0;
    NSMutableDictionary *storage = PearsSliderStorage(self, YES);
    if ([storage[@"incrementValue"] doubleValue] == value)
        return;
    storage[@"incrementValue"] = @(value);
}

- (double)altIncrementValue
{
    id value = PearsSliderStorage(self, NO)[@"altIncrementValue"];
    return value == nil ? 0.0 : [value doubleValue];
}

- (void)setAltIncrementValue:(double)value
{
    if (!isfinite(value) || value <= 0.0)
        value = 0.0;
    NSMutableDictionary *storage = PearsSliderStorage(self, YES);
    if ([storage[@"altIncrementValue"] doubleValue] == value)
        return;
    storage[@"altIncrementValue"] = @(value);
}

- (double)knobThickness
{
    // Keep size selection in associated storage to preserve Tahoe's measured
    // two-ivar instance layout.
    NSRect bounds = self.bounds;
    if (!isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0)
        return 0.0;
    static const double knobDiameters[] = { 12.0, 10.0, 8.0 };
    NSUInteger size = self.controlSize < 3 ? (NSUInteger)self.controlSize : 0;
    double diameter = knobDiameters[size];
    return fmin(diameter, fmin(bounds.size.width, bounds.size.height) * 0.65);
}

- (unsigned long long)controlSize
{
    return [PearsSliderStorage(self, NO)[@"controlSize"] unsignedLongLongValue];
}

- (void)setControlSize:(unsigned long long)size
{
    if (size > 2)
        size = 0;
    NSMutableDictionary *storage = PearsSliderStorage(self, YES);
    if ([storage[@"controlSize"] unsignedLongLongValue] == size)
        return;
    storage[@"controlSize"] = @(size);
    [self setNeedsDisplay:YES];
}

- (BOOL)acceptsFirstResponder
{
    return self.isEnabled;
}

- (void)keyDown:(NSEvent *)event
{
    if (!self.isEnabled || event == nil || event.type != NSEventTypeKeyDown) {
        [super keyDown:event];
        return;
    }
    double increment = self.incrementValue;
    if (!isfinite(increment) || increment <= 0.0)
        increment = (self.maximumValue - self.minimumValue) / 10.0;
    if (!isfinite(increment) || increment <= 0.0)
        increment = 1.0;
    if (event.modifierFlags & NSEventModifierFlagOption) {
        double alternate = self.altIncrementValue;
        if (isfinite(alternate) && alternate > 0.0)
            increment = alternate;
    }
    double oldValue = self.value;
    BOOL handled = YES;
    switch (event.keyCode) {
        case 123: case 125: // left/down
            self.value = oldValue - increment;
            break;
        case 124: case 126: // right/up
            self.value = oldValue + increment;
            break;
        case 115: // Home
            self.value = self.minimumValue;
            break;
        case 119: // End
            self.value = self.maximumValue;
            break;
        case 116: // Page Up
            self.value = oldValue + increment * 10.0;
            break;
        case 121: // Page Down
            self.value = oldValue - increment * 10.0;
            break;
        default:
            handled = NO;
            break;
    }
    if (!handled) {
        [super keyDown:event];
        return;
    }
    if (self.value != oldValue && self.action != NULL)
        [self sendAction:self.action to:self.target];
}

- (BOOL)accessibilityPerformIncrement
{
    if (!self.isEnabled) return NO;
    double increment = self.incrementValue;
    if (!isfinite(increment) || increment <= 0.0)
        increment = self.altIncrementValue;
    if (!isfinite(increment) || increment <= 0.0)
        return NO;
    double oldValue = self.value;
    self.value = oldValue + increment;
    if (self.value != oldValue && self.action != NULL)
        [self sendAction:self.action to:self.target];
    return self.value != oldValue;
}

- (BOOL)accessibilityPerformDecrement
{
    if (!self.isEnabled) return NO;
    double increment = self.incrementValue;
    if (!isfinite(increment) || increment <= 0.0)
        increment = self.altIncrementValue;
    if (!isfinite(increment) || increment <= 0.0)
        return NO;
    double oldValue = self.value;
    self.value = oldValue - increment;
    if (self.value != oldValue && self.action != NULL)
        [self sendAction:self.action to:self.target];
    return self.value != oldValue;
}

- (BOOL)isVertical
{
    return [PearsSliderStorage(self, NO)[@"vertical"] boolValue];
}

- (void)setVertical:(BOOL)value
{
    PearsSliderStorage(self, YES)[@"vertical"] = @(value);
    [self setNeedsDisplay:YES];
}

- (unsigned long long)sliderType
{
    return [PearsSliderStorage(self, NO)[@"sliderType"] unsignedLongLongValue];
}

- (void)setSliderType:(unsigned long long)value
{
    PearsSliderStorage(self, YES)[@"sliderType"] = @(value);
    [self setNeedsDisplay:YES];
}

- (void)drawRect:(NSRect)dirtyRect
{
    NSRect bounds = self.bounds;
    if (!isfinite(bounds.origin.x) || !isfinite(bounds.origin.y) ||
        !isfinite(bounds.size.width) || !isfinite(bounds.size.height) ||
        !isfinite(dirtyRect.origin.x) || !isfinite(dirtyRect.origin.y) ||
        !isfinite(dirtyRect.size.width) || !isfinite(dirtyRect.size.height) ||
        bounds.size.width <= 0.0 || bounds.size.height <= 0.0 ||
        dirtyRect.size.width <= 0.0 || dirtyRect.size.height <= 0.0)
        return;

    id sliderCell = self.cell;
    SEL cellDraw = @selector(drawWithFrame:inView:);
    if ([sliderCell respondsToSelector:cellDraw]) {
        ((void (*)(id, SEL, NSRect, id))objc_msgSend)(sliderCell,
            cellDraw, bounds, self);
        return;
    }
    if (PearsSliderDrawFromProvider(self.cell, bounds, self) ||
        PearsSliderDrawFromProvider(self, bounds, self))
        return;

    NSGraphicsContext *graphics = [NSGraphicsContext currentContext];
    CGContextRef context = graphics.CGContext;
    if (context == NULL)
        return;

    CGContextSaveGState(context);
    CGContextClipToRect(context, CGRectMake(dirtyRect.origin.x,
        dirtyRect.origin.y, dirtyRect.size.width, dirtyRect.size.height));

    double minimum = self.minimumValue;
    double maximum = self.maximumValue;
    double value = self.value;
    double fraction = 0.5;
    if (isfinite(minimum) && isfinite(maximum) && isfinite(value) &&
        maximum > minimum) {
        fraction = (value - minimum) / (maximum - minimum);
        if (!isfinite(fraction))
            fraction = value <= minimum ? 0.0 : 1.0;
        if (fraction < 0.0)
            fraction = 0.0;
        else if (fraction > 1.0)
            fraction = 1.0;
    }

    double width = bounds.size.width;
    double height = bounds.size.height;
    double x = bounds.origin.x;
    double y = bounds.origin.y;
    double knobDiameter = self.knobThickness;
    double knobFraction = PearsSliderDisplayFraction(self, fraction);
    NSRect track;
    NSRect knob;
    double travel = 0.0;
    track = PearsSliderTrackRect(self, knobDiameter, &travel);
    if (self.isVertical) {
        knob = NSMakeRect(x + (width - knobDiameter) * 0.5,
                          y + knobFraction * travel,
                          knobDiameter, knobDiameter);
    } else {
        knob = NSMakeRect(x + fraction * travel,
                          y + (height - knobDiameter) * 0.5,
                          knobDiameter, knobDiameter);
    }

    BOOL activeWindow = self.window == nil || self.window.keyWindow;
    CGFloat stateAlpha = self.isEnabled ? (activeWindow ? 1.0 : 0.72) : 0.45;
    CGContextSetAlpha(context, stateAlpha);
    [[NSColor controlBackgroundColor] setFill];
    CGContextFillRect(context, CGRectMake(track.origin.x, track.origin.y,
        track.size.width, track.size.height));
    NSRect activeTrack = track;
    double activeFraction = fraction;
    if (self.isVertical) {
        activeTrack.origin.y = knob.origin.y + knob.size.height * 0.5;
        activeTrack.size.height = fmax(0.0, track.origin.y + track.size.height -
                                            activeTrack.origin.y);
        activeTrack.origin.y = knob.origin.y + knob.size.height * 0.5;
        if ([self isFlipped]) {
            activeTrack.origin.y = track.origin.y;
            activeTrack.size.height = fmax(0.0, knob.origin.y + knob.size.height * 0.5 -
                                                track.origin.y);
        }
    } else {
        if (self.userInterfaceLayoutDirection == 1) {
            activeTrack.origin.x = knob.origin.x + knob.size.width * 0.5;
            activeTrack.size.width = fmax(0.0, NSMaxX(track) - activeTrack.origin.x);
        } else {
            activeTrack.size.width *= activeFraction;
        }
    }
    [[NSColor selectedControlColor] setFill];
    CGContextFillRect(context, CGRectMake(activeTrack.origin.x, activeTrack.origin.y,
        activeTrack.size.width, activeTrack.size.height));
    for (long long index = 0; index < self.numberOfTickMarks; index++) {
        NSRect mark = [self rectOfTickMarkAtIndex:index];
        if (mark.size.width > 0.0 && mark.size.height > 0.0)
            CGContextFillRect(context, CGRectMake(mark.origin.x, mark.origin.y,
                mark.size.width, mark.size.height));
    }
    [[NSColor controlTextColor] setFill];
    CGContextFillEllipseInRect(context, CGRectMake(knob.origin.x, knob.origin.y,
        knob.size.width, knob.size.height));
    CGContextSetAlpha(context, 1.0);
    if (self.window.firstResponder == self) {
        [[NSColor selectedControlColor] setStroke];
        CGContextSetLineWidth(context, 1.0);
        CGContextStrokeEllipseInRect(context, CGRectMake(knob.origin.x - 2.0,
            knob.origin.y - 2.0, knob.size.width + 4.0, knob.size.height + 4.0));
    }
    CGContextRestoreGState(context);
}

- (NSString *)accessibilityLabel { return @"Slider"; }
- (id)accessibilityValue { return @(self.value); }
- (id)accessibilityRole { return @"AXSlider"; }
- (id)accessibilityRoleAttribute { return @"AXSlider"; }
- (id)accessibilityValueAttribute { return [self accessibilityValue]; }
- (id)accessibilityMinValueAttribute { return @(self.minimumValue); }
- (id)accessibilityMaxValueAttribute { return @(self.maximumValue); }
- (id)accessibilityMinValue { return @(self.minimumValue); }
- (id)accessibilityMaxValue { return @(self.maximumValue); }
- (id)accessibilityHelp { return @"Adjusts a value within the minimum and maximum range."; }
- (id)accessibilityHelpAttribute { return [self accessibilityHelp]; }
- (signed char)isAccessibilityEnabled { return self.isEnabled; }
- (signed char)accessibilityEnabledAttribute { return self.isEnabled; }
- (signed char)isAccessibilityFocused { return self.window != nil &&
    self.window.firstResponder == self; }
- (signed char)accessibilityFocusedAttribute { return [self isAccessibilityFocused]; }
- (NSArray *)accessibilityChildrenAttribute { return @[]; }
- (NSArray *)accessibilityActionNames { return @[@"AXIncrement", @"AXDecrement"]; }
- (BOOL)accessibilityPerformAction:(NSString *)action
{
    if ([action isEqualToString:@"AXIncrement"]) return [self accessibilityPerformIncrement];
    if ([action isEqualToString:@"AXDecrement"]) return [self accessibilityPerformDecrement];
    return NO;
}

@end
