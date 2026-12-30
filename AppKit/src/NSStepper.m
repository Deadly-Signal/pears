// SPDX-License-Identifier: MIT
#import <AppKit/NSStepper.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
#import <math.h>

@interface NSStepperState : NSObject {
@public
    double minimum;
    double maximum;
    double increment;
    signed char wraps;
    signed char autorepeat;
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
    if (oldMinimum != state->minimum || oldMaximum != state->maximum)
        [self setNeedsDisplay:YES];
}

- (void)setIncrement:(double)value
{
    if (isfinite(value) && value > 0.0)
        PearsStepperState(self)->increment = value;
}

- (void)setValueWraps:(signed char)value
{
    PearsStepperState(self)->wraps = value != 0;
}
- (void)setAutorepeat:(signed char)value
{
    PearsStepperState(self)->autorepeat = value != 0;
}

- (void)setDoubleValue:(double)value
{
    if (!isfinite(value)) return;
    NSStepperState *state = PearsStepperState(self);
    double bounded = fmin(state->maximum, fmax(state->minimum, value));
    if (self.doubleValue != bounded) {
        [super setObjectValue:@(bounded)];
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
    [self setNeedsDisplay:YES];
}

- (void)_doSingleStep:(signed char)step
{
    if (step == 0 || !self.isEnabled) return;
    NSStepperState *state = PearsStepperState(self);
    double current = self.doubleValue;
    double delta = step > 0 ? state->increment : -state->increment;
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
    return NSPointInRect(localPoint, PearsStepperUpperPartRect(rect)) ? 1 : -1;
}
- (NSString *)accessibilityLabel { return @"Stepper"; }
- (id)accessibilityValue { return self.objectValue ?: @([self minValue]); }
- (signed char)accessibilityPerformIncrement
{
    if (!self.isEnabled) return 0;
    [self moveUp:nil];
    return 1;
}
- (signed char)accessibilityPerformDecrement
{
    if (!self.isEnabled) return 0;
    [self moveDown:nil];
    return 1;
}

// TODO: cell/model delegation, tracking, autorepeat timing and rendering remain incomplete.
@end
