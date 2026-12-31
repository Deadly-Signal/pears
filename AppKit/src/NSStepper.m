// SPDX-License-Identifier: MIT
#import <AppKit/NSStepper.h>
#import <Foundation/NSNumber.h>
#import <AppKit/NSCell.h>
#import <AppKit/NSEvent.h>
#import <AppKit/NSApplication.h>
#import <AppKit/NSWindow.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <math.h>
#include <float.h>

@interface NSControl (PearsStepperCellAccess)
- (NSCell *)cell;
- (void)setCell:(NSCell *)cell;
@end

@interface NSCell (PearsStepperCellRendering)
- (void)drawWithFrame:(NSRect)frame inView:(NSView *)view;
- (void)setMinValue:(double)value;
- (void)setMaxValue:(double)value;
- (void)setIncrement:(double)value;
- (void)setValueWraps:(signed char)value;
- (void)setAutorepeat:(signed char)value;
@end

@interface NSDate : NSObject
+ (instancetype)dateWithTimeIntervalSinceNow:(double)interval;
+ (NSDate *)distantFuture;
+ (double)timeIntervalSinceReferenceDate;
@end

@interface NSStepperState : NSObject {
@public
    double minimum;
    double maximum;
    double increment;
    double activeIncrement;
    signed char wraps;
    signed char autorepeat;
    signed char highlighted;
}
@end
@implementation NSStepperState
@end

static char PearsStepperStateKey;

static NSStepperState *PearsStepperState(NSStepper *stepper)
{
    NSStepperState *state = objc_getAssociatedObject(stepper, &PearsStepperStateKey);
    if (state == nil) {
        state = [[NSStepperState alloc] init];
        state->minimum = 0.0;
        state->maximum = 59.0;
        state->increment = 1.0;
        state->activeIncrement = 1.0;
        state->autorepeat = 1;
        objc_setAssociatedObject(stepper, &PearsStepperStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static NSRect PearsStepperUpperPartRect(NSRect rect)
{
    CGFloat upperHeight = rect.size.height / 2.0;
    return NSMakeRect(rect.origin.x, rect.origin.y + rect.size.height - upperHeight,
                      rect.size.width, upperHeight);
}

static BOOL PearsStepperDrawFromProvider(id object, NSRect frame, id view)
{
    SEL accessors[] = {
        sel_registerName("_visualProvider"), sel_registerName("visualProvider"),
        sel_registerName("_stepperVisualProvider"),
        sel_registerName("stepperVisualProvider")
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

@implementation NSStepper

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self)
        (void)PearsStepperState(self);
    return self;
}

- (double)minValue { return PearsStepperState(self)->minimum; }
- (double)maxValue { return PearsStepperState(self)->maximum; }
- (double)increment { return PearsStepperState(self)->increment; }
- (signed char)valueWraps { return PearsStepperState(self)->wraps; }
- (signed char)autorepeat { return PearsStepperState(self)->autorepeat; }
- (double)doubleValue
{
    id value = self.objectValue;
    return [value respondsToSelector:@selector(doubleValue)] ?
        [value doubleValue] : [self minValue];
}

- (void)setMinValue:(double)value
{
    if (!isfinite(value)) return;
    NSStepperState *state = PearsStepperState(self);
    double oldMinimum = state->minimum;
    double oldMaximum = state->maximum;
    state->minimum = value;
    if (state->maximum < value) state->maximum = value;
    [self setDoubleValue:self.doubleValue];
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(setMinValue:)])
        [cell setMinValue:state->minimum];
    if ([cell respondsToSelector:@selector(setMaxValue:)])
        [cell setMaxValue:state->maximum];
    if ([cell respondsToSelector:@selector(setDoubleValue:)])
        [cell setDoubleValue:self.doubleValue];
    if (oldMinimum != state->minimum || oldMaximum != state->maximum)
        [self setNeedsDisplay:YES];
}

- (void)setMaxValue:(double)value
{
    if (!isfinite(value)) return;
    NSStepperState *state = PearsStepperState(self);
    double oldMinimum = state->minimum;
    double oldMaximum = state->maximum;
    state->maximum = value < state->minimum ? state->minimum : value;
    [self setDoubleValue:self.doubleValue];
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(setMaxValue:)])
        [cell setMaxValue:state->maximum];
    if ([cell respondsToSelector:@selector(setDoubleValue:)])
        [cell setDoubleValue:self.doubleValue];
    if (oldMinimum != state->minimum || oldMaximum != state->maximum)
        [self setNeedsDisplay:YES];
}

- (void)setIncrement:(double)value
{
    if (isfinite(value) && value > 0.0) {
        PearsStepperState(self)->increment = value;
        id cell = self.cell;
        if ([cell respondsToSelector:@selector(setIncrement:)])
            [cell setIncrement:value];
        [self setNeedsDisplay:YES];
    }
}

- (void)setValueWraps:(signed char)value
{
    PearsStepperState(self)->wraps = value != 0;
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(setValueWraps:)])
        [cell setValueWraps:value != 0];
    [self setNeedsDisplay:YES];
}
- (void)setAutorepeat:(signed char)value
{
    PearsStepperState(self)->autorepeat = value != 0;
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(setAutorepeat:)])
        [cell setAutorepeat:value != 0];
}

- (void)setCell:(NSCell *)cell
{
    [super setCell:cell];
    if ([cell respondsToSelector:@selector(setDoubleValue:)])
        [cell setDoubleValue:self.doubleValue];
    if ([cell respondsToSelector:@selector(setMinValue:)])
        [cell setMinValue:self.minValue];
    if ([cell respondsToSelector:@selector(setMaxValue:)])
        [cell setMaxValue:self.maxValue];
    if ([cell respondsToSelector:@selector(setIncrement:)])
        [cell setIncrement:self.increment];
    if ([cell respondsToSelector:@selector(setValueWraps:)])
        [cell setValueWraps:self.valueWraps];
    if ([cell respondsToSelector:@selector(setAutorepeat:)])
        [cell setAutorepeat:self.autorepeat];
}

- (void)setHighlighted:(signed char)value
{
    NSStepperState *state = PearsStepperState(self);
    signed char highlighted = value != 0;
    if (state->highlighted == highlighted) return;
    state->highlighted = highlighted;
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(setHighlighted:)])
        [cell setHighlighted:highlighted];
    [self setNeedsDisplay:YES];
}

- (signed char)isHighlighted { return PearsStepperState(self)->highlighted; }

- (void)setDoubleValue:(double)value
{
    if (!isfinite(value)) return;
    NSStepperState *state = PearsStepperState(self);
    double bounded = fmin(state->maximum, fmax(state->minimum, value));
    if (self.doubleValue != bounded) {
        [super setObjectValue:@(bounded)];
        id cell = self.cell;
        if ([cell respondsToSelector:@selector(setDoubleValue:)])
            [cell setDoubleValue:bounded];
        [self setNeedsDisplay:YES];
    }
}

- (void)setObjectValue:(id)value
{
    if ([value respondsToSelector:@selector(doubleValue)]) {
        double numericValue = [value doubleValue];
        if (isfinite(numericValue)) {
            [self setDoubleValue:numericValue];
            return;
        }
    }
    [super setObjectValue:value];
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(setObjectValue:)])
        [cell setObjectValue:value];
    [self setNeedsDisplay:YES];
}

- (void)_doSingleStep:(signed char)step
{
    if (step == 0 || !self.isEnabled) return;
    NSStepperState *state = PearsStepperState(self);
    double current = self.doubleValue;
    double increment = state->activeIncrement > 0.0 &&
        isfinite(state->activeIncrement) ? state->activeIncrement : state->increment;
    double delta = step > 0 ? increment : -increment;
    double value = current + delta;
    if (!isfinite(value) && !state->wraps) {
        /* Avoid overflowing the numeric domain on an otherwise valid step. */
        value = delta > 0.0 ? state->maximum : state->minimum;
    }
    if (state->wraps) {
        long double minimum = (long double)state->minimum;
        long double maximum = (long double)state->maximum;
        long double range = maximum - minimum;
        /*
         * A step that crosses either endpoint wraps to the opposite endpoint.
         * Keep an oversized increment bounded as well; wrapping by the
         * remainder preserves the configured step instead of discarding it.
         * Widen before subtracting: two finite double endpoints can have a
         * difference larger than DBL_MAX, even though that range is valid.
         */
        if (range > 0.0L) {
            long double position = (long double)current - minimum;
            long double movement = (long double)delta;
            long double wrapped = fmodl(position + movement, range);
            if (wrapped < 0.0L) wrapped += range;
            /*
             * The upper endpoint is included in the control's value domain.
             * Preserve it when a decrement lands there exactly; incrementing
             * through the upper endpoint still wraps to the minimum.
             */
            if (step < 0 && wrapped == 0.0L && position + movement < 0.0L)
                value = state->maximum;
            else
                value = (double)(minimum + wrapped);
        } else {
            /* Equal bounds have no distinct value to wrap to. */
            value = state->minimum;
        }
    }
    if (value == current) return;
    [self setDoubleValue:value];
    [self sendAction:self.action to:self.target];
}

- (void)drawRect:(NSRect)dirtyRect
{
    if (!isfinite(dirtyRect.origin.x) || !isfinite(dirtyRect.origin.y) ||
        !isfinite(dirtyRect.size.width) || !isfinite(dirtyRect.size.height) ||
        dirtyRect.size.width <= 0.0 || dirtyRect.size.height <= 0.0)
        return;
    id cell = self.cell;
    if ([cell respondsToSelector:@selector(drawWithFrame:inView:)]) {
        [cell drawWithFrame:self.bounds inView:self];
        return;
    }
    if (PearsStepperDrawFromProvider(cell, self.bounds, self) ||
        PearsStepperDrawFromProvider(self, self.bounds, self))
        return;
    // Preserve a size-adaptive, deterministic approximation when no provider
    // implements a recognized drawing entry point.
    NSGraphicsContext *graphics = [NSGraphicsContext currentContext];
    CGContextRef context = graphics.CGContext;
    if (context == NULL) return;
    NSRect bounds = self.bounds;
    CGContextSaveGState(context);
    CGContextClipToRect(context, CGRectMake(dirtyRect.origin.x, dirtyRect.origin.y,
        dirtyRect.size.width, dirtyRect.size.height));
    CGContextSetAlpha(context, self.isEnabled ?
        ((self.window == nil || self.window.keyWindow) ? 1.0 : 0.72) : 0.45);
    [[NSColor controlBackgroundColor] setFill];
    NSRectFill(bounds);
    CGFloat midY = bounds.origin.y + bounds.size.height * 0.5;
    CGFloat midX = bounds.origin.x + bounds.size.width * 0.5;
    CGContextSetRGBStrokeColor(context, 0.45, 0.45, 0.45, 1.0);
    CGContextSetLineWidth(context, 1.0);
    CGContextMoveToPoint(context, bounds.origin.x, midY);
    CGContextAddLineToPoint(context, bounds.origin.x + bounds.size.width, midY);
    CGContextStrokePath(context);
    [[NSColor controlTextColor] setFill];
    CGFloat arrowWidth = fmin(6.0, fmax(1.0, bounds.size.width * 0.32));
    CGFloat arrowHeight = fmin(3.5, fmax(1.0, bounds.size.height * 0.12));
    CGContextMoveToPoint(context, midX - arrowWidth, midY + bounds.size.height * 0.25);
    CGContextAddLineToPoint(context, midX + arrowWidth, midY + bounds.size.height * 0.25);
    CGContextAddLineToPoint(context, midX, midY + bounds.size.height * 0.25 + arrowHeight);
    CGContextClosePath(context);
    CGContextFillPath(context);
    CGContextMoveToPoint(context, midX - arrowWidth, midY - bounds.size.height * 0.25);
    CGContextAddLineToPoint(context, midX + arrowWidth, midY - bounds.size.height * 0.25);
    CGContextAddLineToPoint(context, midX, midY - bounds.size.height * 0.25 - arrowHeight);
    CGContextClosePath(context);
    CGContextFillPath(context);
    CGContextRestoreGState(context);
}

- (void)mouseDown:(NSEvent *)event
{
    if (!self.isEnabled || event == nil) return;
    NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
    NSRect trackingRect = self.bounds;
    long long direction = [self hitTestForPoint:point inTrackingRect:trackingRect
                                inReferenceView:nil];
    if (direction == 0) return;
    NSStepperState *state = PearsStepperState(self);
    state->activeIncrement = state->increment;
    if ((event.modifierFlags & NSEventModifierFlagOption) != 0 &&
        isfinite(state->increment) && state->increment <= DBL_MAX / 10.0)
        state->activeIncrement = state->increment * 10.0;
    self->_trackingState.trackingRect = trackingRect;
    self->_trackingState.isTrackingUp = direction > 0;
    self->_trackingState.lastActionTimestamp = event.timestamp;
    [self setHighlighted:YES];
    [self _doSingleStep:(signed char)direction];
    if (state->autorepeat) {
        double nextRepeatTimestamp = event.timestamp + 0.5;
        signed char repeatActive = 1;
        for (;;) {
            NSEvent *next = [NSApp nextEventMatchingMask:
                ((1ULL << NSEventTypeLeftMouseDragged) | (1ULL << NSEventTypeLeftMouseUp))
                untilDate:[NSDate dateWithTimeIntervalSinceNow:0.05]
                inMode:@"NSDefaultRunLoopMode" dequeue:YES];
            double now = next == nil ? [NSDate timeIntervalSinceReferenceDate] :
                                        next.timestamp;
            if (next != nil && next.type == NSEventTypeLeftMouseUp) break;
            if (next != nil) {
                NSPoint dragPoint = [self convertPoint:next.locationInWindow fromView:nil];
                long long dragDirection = [self hitTestForPoint:dragPoint
                                                 inTrackingRect:trackingRect
                                                inReferenceView:nil];
                repeatActive = dragDirection == direction;
                if (!repeatActive) {
                    nextRepeatTimestamp = now + 0.05;
                    continue;
                }
            }
            if (repeatActive && now >= nextRepeatTimestamp) {
                [self _doSingleStep:(signed char)direction];
                self->_trackingState.lastActionTimestamp = now;
                nextRepeatTimestamp += 0.05;
                if (nextRepeatTimestamp <= now)
                    nextRepeatTimestamp = now + 0.05;
            }
        }
    } else {
            NSEvent *up = [NSApp nextEventMatchingMask:(1ULL << NSEventTypeLeftMouseUp)
            untilDate:[NSDate distantFuture] inMode:@"NSDefaultRunLoopMode" dequeue:YES];
        (void)up;
    }
    [self setHighlighted:NO];
    state->activeIncrement = state->increment;
}

- (BOOL)acceptsFirstResponder { return self.isEnabled; }

- (void)keyDown:(NSEvent *)event
{
    if (!self.isEnabled || event == nil || event.type != NSEventTypeKeyDown) {
        [super keyDown:event];
        return;
    }
    NSStepperState *state = PearsStepperState(self);
    signed char direction = 0;
    switch (event.keyCode) {
        case 126: case 124: direction = 1; break; /* up/right */
        case 125: case 123: direction = -1; break; /* down/left */
        case 116: case 121: /* Page Up / Page Down */
            state->activeIncrement = state->increment * 10.0;
            if (!isfinite(state->activeIncrement))
                state->activeIncrement = DBL_MAX;
            direction = event.keyCode == 116 ? 1 : -1;
            [self _doSingleStep:direction];
            state->activeIncrement = state->increment;
            return;
        default: [super keyDown:event]; return;
    }
    state->activeIncrement = state->increment;
    if ((event.modifierFlags & NSEventModifierFlagOption) != 0 &&
        state->increment <= DBL_MAX / 10.0)
        state->activeIncrement = state->increment * 10.0;
    [self _doSingleStep:direction];
    state->activeIncrement = state->increment;
}

- (void)moveUp:(id)sender { (void)sender; [self _doSingleStep:1]; }
- (void)moveDown:(id)sender { (void)sender; [self _doSingleStep:-1]; }
- (long long)hitTestForPoint:(NSPoint)point inTrackingRect:(NSRect)rect
             inReferenceView:(NSView *)view
{
    NSPoint localPoint = view == nil ? point : [self convertPoint:point fromView:view];
    if (!isfinite(localPoint.x) || !isfinite(localPoint.y) ||
        !isfinite(rect.origin.x) || !isfinite(rect.origin.y) ||
        !isfinite(rect.size.width) || !isfinite(rect.size.height) ||
        rect.size.width <= 0.0 || rect.size.height <= 0.0 ||
        !NSPointInRect(localPoint, rect))
        return 0;
    NSRect upper = PearsStepperUpperPartRect(rect);
    if (NSPointInRect(localPoint, upper)) return 1;
    return localPoint.y < upper.origin.y ? -1 : 0;
}
- (NSString *)accessibilityLabel { return @"Stepper"; }
- (id)accessibilityValue { return @(self.doubleValue); }
- (id)accessibilityRole { return @"AXIncrementor"; }
- (id)accessibilityRoleAttribute { return @"AXIncrementor"; }
- (id)accessibilityValueAttribute { return [self accessibilityValue]; }
- (id)accessibilityMinValueAttribute { return @(self.minValue); }
- (id)accessibilityMaxValueAttribute { return @(self.maxValue); }
- (id)accessibilityHelp { return @"Increments or decrements the current value."; }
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
- (signed char)accessibilityPerformIncrement
{
    if (!self.isEnabled) return 0;
    double oldValue = self.doubleValue;
    [self moveUp:nil];
    return self.doubleValue != oldValue;
}
- (signed char)accessibilityPerformDecrement
{
    if (!self.isEnabled) return 0;
    double oldValue = self.doubleValue;
    [self moveDown:nil];
    return self.doubleValue != oldValue;
}

@end
