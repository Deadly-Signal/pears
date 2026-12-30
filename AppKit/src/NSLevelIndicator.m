// SPDX-License-Identifier: MIT
#import <AppKit/NSLevelIndicator.h>
#import <objc/message.h>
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
    NSLevelIndicatorPlaceholderVisibility placeholderVisibility;
    NSImage *ratingImage;
    NSImage *ratingPlaceholderImage;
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

static void PearsSetCellValue(id cell, SEL selector, double value)
{
    if ([cell respondsToSelector:selector]) {
        ((void (*)(id, SEL, double))objc_msgSend)(cell, selector, value);
    }
}

static void PearsSetCellInteger(id cell, SEL selector, long long value)
{
    if ([cell respondsToSelector:selector]) {
        ((void (*)(id, SEL, long long))objc_msgSend)(cell, selector, value);
    }
}

static void PearsSetCellUnsigned(id cell, SEL selector, unsigned long long value)
{
    if ([cell respondsToSelector:selector]) {
        ((void (*)(id, SEL, unsigned long long))objc_msgSend)(cell, selector, value);
    }
}

static void PearsSetCellFlag(id cell, SEL selector, signed char value)
{
    if ([cell respondsToSelector:selector]) {
        ((void (*)(id, SEL, signed char))objc_msgSend)(cell, selector, value);
    }
}

static void PearsSyncLevelIndicatorCell(NSLevelIndicator *indicator, id cell)
{
    NSLevelIndicatorState *state = PearsLevelState(indicator);
    PearsSetCellUnsigned(cell, sel_registerName("setLevelIndicatorStyle:"),
                         state->style);
    PearsSetCellValue(cell, sel_registerName("setMinValue:"), state->minimum);
    PearsSetCellValue(cell, sel_registerName("setMaxValue:"), state->maximum);
    PearsSetCellValue(cell, sel_registerName("setWarningValue:"), state->warning);
    PearsSetCellValue(cell, sel_registerName("setCriticalValue:"), state->critical);
    PearsSetCellUnsigned(cell, sel_registerName("setTickMarkPosition:"),
                         state->tickMarkPosition);
    PearsSetCellInteger(cell, sel_registerName("setNumberOfTickMarks:"),
                        state->numberOfTickMarks);
    PearsSetCellInteger(cell, sel_registerName("setNumberOfMajorTickMarks:"),
                        state->numberOfMajorTickMarks);
    PearsSetCellFlag(cell, sel_registerName("setSelectable:"), state->editable);
    PearsSetCellInteger(cell, sel_registerName("setPlaceholderVisibility:"),
                        (long long)state->placeholderVisibility);
    if ([cell respondsToSelector:sel_registerName("setRatingImage:")]) {
        ((void (*)(id, SEL, id))objc_msgSend)(
            cell, sel_registerName("setRatingImage:"), state->ratingImage);
    }
    if ([cell respondsToSelector:sel_registerName("setRatingPlaceholderImage:")]) {
        ((void (*)(id, SEL, id))objc_msgSend)(
            cell, sel_registerName("setRatingPlaceholderImage:"),
            state->ratingPlaceholderImage);
    }
    if ([cell respondsToSelector:sel_registerName("setDoubleValue:")]) {
        ((void (*)(id, SEL, double))objc_msgSend)(
            cell, sel_registerName("setDoubleValue:"), state->current);
    }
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
- (signed char)drawsTieredCapacityLevels
{
    id cell = ((id (*)(id, SEL))objc_msgSend)(self, sel_registerName("cell"));
    if (cell == nil) return 0;
    SEL selector = sel_registerName("drawsTieredCapacityLevels");
    if (![cell respondsToSelector:selector]) return 0;
    return ((signed char (*)(id, SEL))objc_msgSend)(cell, selector) != 0;
}
- (NSLevelIndicatorPlaceholderVisibility)placeholderVisibility
{
    return PearsLevelState(self)->placeholderVisibility;
}

- (NSImage *)ratingImage
{
    return PearsLevelState(self)->ratingImage;
}

- (void)setRatingImage:(NSImage *)image
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->ratingImage == image) return;
    state->ratingImage = image;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (NSImage *)ratingPlaceholderImage
{
    return PearsLevelState(self)->ratingPlaceholderImage;
}

- (void)setRatingPlaceholderImage:(NSImage *)image
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->ratingPlaceholderImage == image) return;
    state->ratingPlaceholderImage = image;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)setPlaceholderVisibility:(NSLevelIndicatorPlaceholderVisibility)visibility
{
    /*
     * Tahoe stores placeholder visibility in a two-bit cell flag. Keep the
     * public state within that representable range rather than allowing
     * unknown values to leak into rendering or cell synchronization.
     */
    if (visibility > NSLevelIndicatorPlaceholderVisibilityNever) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->placeholderVisibility == visibility) return;
    state->placeholderVisibility = visibility;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)setDrawsTieredCapacityLevels:(signed char)levels
{
    id cell = ((id (*)(id, SEL))objc_msgSend)(self, sel_registerName("cell"));
    if (cell == nil) return;
    SEL selector = sel_registerName("setDrawsTieredCapacityLevels:");
    if (![cell respondsToSelector:selector]) return;
    ((void (*)(id, SEL, signed char))objc_msgSend)(cell, selector, levels != 0);
    [self setNeedsDisplay:YES];
}

- (void)setTickMarkPosition:(NSTickMarkPosition)position
{
    if (position != NSTickMarkPositionBelow && position != NSTickMarkPositionAbove) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->tickMarkPosition == position) return;
    state->tickMarkPosition = position;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)setNumberOfTickMarks:(long long)marks
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    long long bounded = marks < 0 ? 0 : marks;
    if (state->numberOfTickMarks == bounded) return;
    state->numberOfTickMarks = bounded;
    if (state->numberOfMajorTickMarks > bounded) state->numberOfMajorTickMarks = bounded;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)setNumberOfMajorTickMarks:(long long)marks
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    long long bounded = marks < 0 ? 0 : marks;
    if (bounded > state->numberOfTickMarks) bounded = state->numberOfTickMarks;
    if (state->numberOfMajorTickMarks == bounded) return;
    state->numberOfMajorTickMarks = bounded;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (double)tickMarkValueAtIndex:(long long)index
{
    id cell = ((id (*)(id, SEL))objc_msgSend)(self, sel_registerName("cell"));
    SEL selector = @selector(tickMarkValueAtIndex:);
    if (cell != nil && [cell respondsToSelector:selector]) {
        return ((double (*)(id, SEL, long long))objc_msgSend)(
            cell, selector, index);
    }

    NSLevelIndicatorState *state = PearsLevelState(self);
    if (index < 0 || index >= state->numberOfTickMarks) return NAN;
    if (state->numberOfTickMarks == 1) {
        /*
         * Scale before adding so large finite endpoints cannot overflow
         * while computing the midpoint.
         */
        return state->minimum * 0.5 + state->maximum * 0.5;
    }
    double fraction = (double)index / (double)(state->numberOfTickMarks - 1);
    /*
     * The direct difference can overflow for opposite-sign extremes.
     * Weighted endpoints keep the interpolation within the input range.
     */
    return state->minimum * (1.0 - fraction) + state->maximum * fraction;
}

- (NSRect)rectOfTickMarkAtIndex:(long long)index
{
    /*
     * Tahoe's view implementation delegates tick geometry to its cell. Keep
     * that boundary intact: a view without a cell has no tick geometry.
     */
    id cell = ((id (*)(id, SEL))objc_msgSend)(self, sel_registerName("cell"));
    if (cell == nil) return NSZeroRect;

    SEL selector = @selector(rectOfTickMarkAtIndex:);
    if (![cell respondsToSelector:selector]) return NSZeroRect;
    NSRect (*sendRect)(id, SEL, long long) =
        (NSRect (*)(id, SEL, long long))objc_msgSend;
    return sendRect(cell, selector, index);
}

- (void)setMinValue:(double)value
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->minimum == value) return;
    state->minimum = value;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)setMaxValue:(double)value
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->maximum == value) return;
    state->maximum = value;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)setWarningValue:(double)value
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->warning == value) return;
    state->warning = value;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)setCriticalValue:(double)value
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->critical == value) return;
    state->critical = value;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)setDoubleValue:(double)value
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->current != value) {
        state->current = value;
        [self updateCell:((id (*)(id, SEL))objc_msgSend)(
            self, sel_registerName("cell"))];
        [self setNeedsDisplay:YES];
    }
}

- (void)setLevelIndicatorStyle:(NSLevelIndicatorStyle)style
{
    if (style > NSRatingLevelIndicatorStyleVibrant) return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->style == style) return;
    state->style = style;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)setEditable:(signed char)editable
{
    PearsLevelState(self)->editable = editable != 0;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (void)updateCell:(id)cell
{
    if (cell == nil) return;
    PearsSyncLevelIndicatorCell(self, cell);
}

// TODO: Add Tahoe visual-provider drawing, tick hit-testing, and tracking.
@end
