// SPDX-License-Identifier: MIT
#import <AppKit/NSLevelIndicator.h>
#import <objc/runtime.h>

#import <math.h>

@interface NSLevelIndicatorState : NSObject {
@public
    double minimum;
    double maximum;
    double warning;
    double critical;
    double current;
    NSLevelIndicatorStyle style;
    signed char editable;
    NSTickMarkPosition tickMarkPosition;
    long long numberOfTickMarks;
    long long numberOfMajorTickMarks;
}
@end

@implementation NSLevelIndicatorState
@end

static NSLevelIndicatorState *PearsLevelState(NSLevelIndicator *indicator)
{
    NSLevelIndicatorState *state =
        objc_getAssociatedObject(indicator, @selector(minValue));
    if (state == nil) {
        state = [[NSLevelIndicatorState alloc] init];
        state->maximum = 1.0;
        state->warning = 0.5;
        state->critical = 0.75;
        state->style = NSContinuousCapacityLevelIndicatorStyle;
        objc_setAssociatedObject(indicator, @selector(minValue), state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

@implementation NSLevelIndicator

- (double)minValue { return PearsLevelState(self)->minimum; }
- (double)maxValue { return PearsLevelState(self)->maximum; }
- (double)warningValue { return PearsLevelState(self)->warning; }
- (double)criticalValue { return PearsLevelState(self)->critical; }
- (double)doubleValue { return PearsLevelState(self)->current; }
- (NSLevelIndicatorStyle)levelIndicatorStyle { return PearsLevelState(self)->style; }
- (signed char)isEditable { return PearsLevelState(self)->editable; }
- (NSTickMarkPosition)tickMarkPosition { return PearsLevelState(self)->tickMarkPosition; }
- (long long)numberOfTickMarks { return PearsLevelState(self)->numberOfTickMarks; }
- (long long)numberOfMajorTickMarks { return PearsLevelState(self)->numberOfMajorTickMarks; }

- (void)setTickMarkPosition:(NSTickMarkPosition)position
{
    if (position != NSTickMarkPositionBelow && position != NSTickMarkPositionAbove) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->tickMarkPosition == position) return;
    state->tickMarkPosition = position;
    [self setNeedsDisplay:YES];
}

- (void)setNumberOfTickMarks:(long long)marks
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    long long bounded = marks < 0 ? 0 : marks;
    if (state->numberOfTickMarks == bounded) return;
    state->numberOfTickMarks = bounded;
    if (state->numberOfMajorTickMarks > bounded) state->numberOfMajorTickMarks = bounded;
    [self setNeedsDisplay:YES];
}

- (void)setNumberOfMajorTickMarks:(long long)marks
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    long long bounded = marks < 0 ? 0 : marks;
    if (bounded > state->numberOfTickMarks) bounded = state->numberOfTickMarks;
    if (state->numberOfMajorTickMarks == bounded) return;
    state->numberOfMajorTickMarks = bounded;
    [self setNeedsDisplay:YES];
}

- (double)tickMarkValueAtIndex:(long long)index
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (index < 0 || index >= state->numberOfTickMarks) return NAN;
    if (state->numberOfTickMarks <= 1) return state->minimum;
    double fraction = (double)index / (double)(state->numberOfTickMarks - 1);
    /*
     * Weighted interpolation avoids overflowing (maximum - minimum) for a
     * valid finite range spanning most of the double domain.
     */
    return state->minimum * (1.0 - fraction) + state->maximum * fraction;
}

- (void)setMinValue:(double)value
{
    if (!isfinite(value)) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    state->minimum = value;
    if (state->maximum < value) state->maximum = value;
    [self setDoubleValue:state->current];
}

- (void)setMaxValue:(double)value
{
    if (!isfinite(value)) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    state->maximum = fmax(state->minimum, value);
    [self setDoubleValue:state->current];
}

- (void)setWarningValue:(double)value
{
    if (!isfinite(value)) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->warning == value) return;
    state->warning = value;
    [self setNeedsDisplay:YES];
}

- (void)setCriticalValue:(double)value
{
    if (!isfinite(value)) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->critical == value) return;
    state->critical = value;
    [self setNeedsDisplay:YES];
}

- (void)setDoubleValue:(double)value
{
    if (!isfinite(value)) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    double bounded = fmin(state->maximum, fmax(state->minimum, value));
    if (state->current != bounded) {
        state->current = bounded;
        [self setNeedsDisplay:YES];
    }
}

- (void)setLevelIndicatorStyle:(NSLevelIndicatorStyle)style
{
    if (style > NSRatingLevelIndicatorStyleVibrant) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->style == style) return;
    state->style = style;
    [self setNeedsDisplay:YES];
}

- (void)setEditable:(signed char)editable
{
    PearsLevelState(self)->editable = editable != 0;
    [self setNeedsDisplay:YES];
}

// TODO: Implement Tahoe level-indicator rendering, hit testing, and cell delegation.
@end
