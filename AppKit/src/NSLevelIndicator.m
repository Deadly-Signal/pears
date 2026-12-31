// SPDX-License-Identifier: MIT
#import <AppKit/NSLevelIndicator.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSImage.h>
#import <Foundation/NSNumber.h>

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
    NSColor *fillColor;
    NSColor *warningFillColor;
    NSColor *criticalFillColor;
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

static double PearsLevelFraction(NSLevelIndicatorState *state)
{
    if (!isfinite(state->minimum) || !isfinite(state->maximum) ||
        !isfinite(state->current) || state->maximum <= state->minimum)
        return 0.0;
    double fraction = (state->current - state->minimum) /
                      (state->maximum - state->minimum);
    if (!isfinite(fraction)) fraction = state->current >= state->maximum ? 1.0 : 0.0;
    return fmax(0.0, fmin(1.0, fraction));
}

/*
 * Provider ivars/selectors are private and vary across AppKit releases. Probe
 * only known accessors, then call a provider drawing entry point only when its
 * Objective-C method has the expected (self, selector, rect, view) shape.
 */
static id PearsLevelVisualProvider(id object, NSLevelIndicatorStyle style)
{
    SEL commonSelectors[] = {
        sel_registerName("_visualProvider"),
        sel_registerName("visualProvider"),
        sel_registerName("_levelIndicatorVisualProvider"),
        sel_registerName("levelIndicatorVisualProvider")
    };
    SEL styleSelectors[] = { NULL, NULL, NULL, NULL, NULL };
    // TODO: Verify private style accessor spellings against the Tahoe cache.
    switch (style) {
        case NSRelevancyLevelIndicatorStyle:
            styleSelectors[0] = sel_registerName("_relevancyVisualProvider");
            styleSelectors[1] = sel_registerName("relevancyVisualProvider");
            break;
        case NSContinuousCapacityLevelIndicatorStyle:
            styleSelectors[0] = sel_registerName("_continuousCapacityVisualProvider");
            styleSelectors[1] = sel_registerName("continuousCapacityVisualProvider");
            break;
        case NSDiscreteCapacityLevelIndicatorStyle:
            styleSelectors[0] = sel_registerName("_discreteCapacityVisualProvider");
            styleSelectors[1] = sel_registerName("discreteCapacityVisualProvider");
            break;
        case NSRatingLevelIndicatorStyle:
            styleSelectors[0] = sel_registerName("_ratingVisualProvider");
            styleSelectors[1] = sel_registerName("ratingVisualProvider");
            break;
        case NSRatingLevelIndicatorStyleVibrant:
            styleSelectors[0] = sel_registerName("_vibrantRatingVisualProvider");
            styleSelectors[1] = sel_registerName("vibrantRatingVisualProvider");
            break;
        default:
            break;
    }
    if (object == nil) return nil;
    for (NSUInteger index = 0; index < 6; index++) {
        SEL selector = index < 2 ? styleSelectors[index] :
            commonSelectors[index - 2];
        if (selector == NULL) continue;
        if (![object respondsToSelector:selector]) continue;
        Method method = class_getInstanceMethod(object_getClass(object), selector);
        if (method == NULL || method_getNumberOfArguments(method) != 2) continue;
        id provider = ((id (*)(id, SEL))objc_msgSend)(object, selector);
        if (provider != nil && provider != object) return provider;
    }
    return nil;
}

static NSColor *PearsLevelColorForValue(NSLevelIndicatorState *state,
                                        double value)
{
    NSColor *color = state->fillColor;
    if (value >= state->critical)
        color = state->criticalFillColor ?: [NSColor redColor];
    else if (value >= state->warning)
        color = state->warningFillColor ?:
            [NSColor colorWithCalibratedRed:0.95 green:0.62 blue:0.12 alpha:1.0];
    return color ?: [NSColor selectedControlColor];
}

static BOOL PearsLevelDrawWithProvider(id provider, NSRect frame, id view)
{
    if (provider == nil) return NO;
    SEL selectors[] = {
        @selector(drawWithFrame:inView:),
        @selector(drawRect:inView:),
        @selector(drawInRect:inView:)
    };
    for (NSUInteger index = 0; index < sizeof(selectors) / sizeof(selectors[0]);
         index++) {
        SEL selector = selectors[index];
        Method method = class_getInstanceMethod(object_getClass(provider), selector);
        if (method == NULL || method_getNumberOfArguments(method) != 4) continue;
        ((void (*)(id, SEL, NSRect, id))objc_msgSend)(provider, selector, frame, view);
        return YES;
    }
    return NO;
}

static void PearsInvalidate(NSLevelIndicator *indicator)
{
    [indicator setNeedsDisplay:YES];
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

- (NSColor *)fillColor { return PearsLevelState(self)->fillColor; }
- (NSColor *)warningFillColor { return PearsLevelState(self)->warningFillColor; }
- (NSColor *)criticalFillColor { return PearsLevelState(self)->criticalFillColor; }

- (void)setFillColor:(NSColor *)color
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->fillColor == color) return;
    state->fillColor = color;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(self, sel_registerName("cell"))];
    PearsInvalidate(self);
}

- (void)setWarningFillColor:(NSColor *)color
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->warningFillColor == color) return;
    state->warningFillColor = color;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(self, sel_registerName("cell"))];
    PearsInvalidate(self);
}

- (void)setCriticalFillColor:(NSColor *)color
{
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->criticalFillColor == color) return;
    state->criticalFillColor = color;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(self, sel_registerName("cell"))];
    PearsInvalidate(self);
}

- (void)drawRect:(NSRect)dirtyRect
{
    if (!isfinite(dirtyRect.origin.x) || !isfinite(dirtyRect.origin.y) ||
        !isfinite(dirtyRect.size.width) || !isfinite(dirtyRect.size.height) ||
        dirtyRect.size.width <= 0.0 || dirtyRect.size.height <= 0.0)
        return;
    NSLevelIndicatorState *state = PearsLevelState(self);
    id cell = ((id (*)(id, SEL))objc_msgSend)(self, sel_registerName("cell"));
    SEL drawSelector = sel_registerName("drawWithFrame:inView:");
    if (cell != nil && [cell respondsToSelector:drawSelector]) {
        void (*draw)(id, SEL, NSRect, id) = (void (*)(id, SEL, NSRect, id))objc_msgSend;
        draw(cell, drawSelector, self.bounds, self);
        return;
    }
    id provider = PearsLevelVisualProvider(cell, state->style);
    if (provider == nil) provider = PearsLevelVisualProvider(self, state->style);
    if (PearsLevelDrawWithProvider(provider, self.bounds, self)) return;
    if ([NSGraphicsContext currentContext].CGContext == NULL) return;
    NSRect bounds = self.bounds;
    CGContextRef context = [NSGraphicsContext currentContext].CGContext;
    CGContextSaveGState(context);
    CGContextClipToRect(context, CGRectMake(dirtyRect.origin.x, dirtyRect.origin.y,
        dirtyRect.size.width, dirtyRect.size.height));
    [[NSColor controlBackgroundColor] setFill];
    NSRectFill(bounds);
    if (bounds.size.width <= 0.0 || bounds.size.height <= 0.0) {
        CGContextRestoreGState(context);
        return;
    }
    NSRect fill = bounds;
    if (state->tickMarkPosition == NSTickMarkPositionAbove)
        fill.origin.y += bounds.size.height * 0.2;
    fill.size.height *= 0.6;
    double fraction = PearsLevelFraction(state);
    if (state->style == NSDiscreteCapacityLevelIndicatorStyle && state->numberOfTickMarks > 1) {
        double steps = (double)(state->numberOfTickMarks - 1);
        fraction = floor(fraction * steps + 0.5) / steps;
    }
    fill.size.width *= fraction;
    NSColor *color = PearsLevelColorForValue(state, state->current);
    if (state->style == NSRatingLevelIndicatorStyle ||
        state->style == NSRatingLevelIndicatorStyleVibrant) {
        NSImage *symbol = state->ratingImage;
        NSImage *placeholder = state->ratingPlaceholderImage;
        // TODO: Confirm the named SF-symbol assets used by Tahoe's rating provider.
        if (symbol == nil)
            symbol = [NSImage imageNamed:@"star.fill"];
        if (placeholder == nil)
            placeholder = [NSImage imageNamed:@"star"];
        long long slots = state->numberOfTickMarks > 0 ?
            state->numberOfTickMarks : 5;
        CGFloat slotWidth = bounds.size.width / (CGFloat)slots;
        double rating = PearsLevelFraction(state) * (double)slots;
        for (long long index = 0; index < slots; index++) {
            NSRect slot = NSMakeRect(bounds.origin.x + (CGFloat)index * slotWidth,
                bounds.origin.y, slotWidth, bounds.size.height);
            double slotProgress = fmax(0.0, fmin(1.0,
                rating - (double)index));
            BOOL showPlaceholder =
                state->placeholderVisibility == NSLevelIndicatorPlaceholderVisibilityAlways ||
                (state->placeholderVisibility == NSLevelIndicatorPlaceholderVisibilityWhileEditing &&
                 state->editable);
            NSImage *image = slotProgress > 0.0 ? symbol :
                (showPlaceholder ? placeholder : nil);
            SEL imageDraw = @selector(drawInRect:fromRect:operation:fraction:);
            if (image != nil && image.isValid && [image respondsToSelector:imageDraw]) {
                if (slotProgress > 0.0 && slotProgress < 1.0) {
                    NSRect filled = slot;
                    filled.size.width *= slotProgress;
                    CGContextSaveGState(context);
                    CGContextClipToRect(context, CGRectMake(filled.origin.x,
                        filled.origin.y, filled.size.width, filled.size.height));
                    ((void (*)(id, SEL, NSRect, NSRect, NSCompositingOperation, double))
                        objc_msgSend)(image, imageDraw, slot, NSZeroRect,
                                      NSCompositeSourceOver,
                                      self.isEnabled ? 1.0 : 0.45);
                    CGContextRestoreGState(context);
                    NSImage *emptyImage = placeholder;
                    if (emptyImage != nil && emptyImage.isValid) {
                        CGContextSaveGState(context);
                        CGContextClipToRect(context, CGRectMake(
                            filled.origin.x + filled.size.width, filled.origin.y,
                            fmax(0.0, slot.size.width - filled.size.width),
                            slot.size.height));
                        ((void (*)(id, SEL, NSRect, NSRect, NSCompositingOperation, double))
                            objc_msgSend)(emptyImage, imageDraw, slot, NSZeroRect,
                                          NSCompositeSourceOver,
                                          self.isEnabled ? 1.0 : 0.45);
                        CGContextRestoreGState(context);
                    }
                } else {
                    ((void (*)(id, SEL, NSRect, NSRect, NSCompositingOperation, double))
                        objc_msgSend)(image, imageDraw, slot, NSZeroRect,
                                      NSCompositeSourceOver,
                                      self.isEnabled ? 1.0 : 0.45);
                }
            } else {
                CGFloat radius = fmin(slotWidth, bounds.size.height) *
                    (state->style == NSRatingLevelIndicatorStyleVibrant ? 0.48 : 0.42);
                CGFloat centerX = slot.origin.x + slot.size.width * 0.5;
                CGFloat centerY = slot.origin.y + slot.size.height * 0.5;
                CGContextBeginPath(context);
                for (int point = 0; point < 10; point++) {
                    double angle = -M_PI_2 + (double)point * M_PI / 5.0;
                    CGFloat pointRadius = (point & 1) ? radius * 0.42 : radius;
                    CGFloat px = centerX + cos(angle) * pointRadius;
                    CGFloat py = centerY + sin(angle) * pointRadius;
                    if (point == 0) CGContextMoveToPoint(context, px, py);
                    else CGContextAddLineToPoint(context, px, py);
                }
                CGContextClosePath(context);
                if (slotProgress > 0.0) {
                    [color setFill];
                    if (slotProgress < 1.0) {
                        NSRect partial = slot;
                        partial.size.width *= slotProgress;
                        CGContextSaveGState(context);
                        CGContextClipToRect(context, CGRectMake(partial.origin.x,
                            partial.origin.y, partial.size.width, partial.size.height));
                    }
                    CGContextFillPath(context);
                    if (slotProgress < 1.0) CGContextRestoreGState(context);
                    if (slotProgress < 1.0) {
                        // Recreate the star path for the unfilled outline.
                        CGContextBeginPath(context);
                        for (int point = 0; point < 10; point++) {
                            double angle = -M_PI_2 + (double)point * M_PI / 5.0;
                            CGFloat pointRadius = (point & 1) ? radius * 0.42 : radius;
                            CGFloat px = centerX + cos(angle) * pointRadius;
                            CGFloat py = centerY + sin(angle) * pointRadius;
                            if (point == 0) CGContextMoveToPoint(context, px, py);
                            else CGContextAddLineToPoint(context, px, py);
                        }
                        CGContextClosePath(context);
                        CGContextSetRGBStrokeColor(context, 0.45, 0.45, 0.45, 1.0);
                        CGContextSetLineWidth(context, 1.0);
                        CGContextStrokePath(context);
                    }
                } else {
                    CGContextSetRGBStrokeColor(context, 0.45, 0.45, 0.45, 1.0);
                    CGContextSetLineWidth(context, 1.0);
                    CGContextStrokePath(context);
                }
            }
        }
        CGContextRestoreGState(context);
        return;
    }
    if (state->style == NSContinuousCapacityLevelIndicatorStyle &&
        state->critical > state->warning &&
        state->current >= state->warning && state->current < state->critical &&
        state->warningFillColor == nil && state->fillColor != nil)
        color = state->fillColor;
    [color setFill];
    if (state->style == NSDiscreteCapacityLevelIndicatorStyle &&
        state->numberOfTickMarks > 0) {
        /*
         * Discrete indicators render one independently colored slot per tick;
         * this keeps the warning/critical boundaries aligned to the scale.
         */
        long long slotCount = state->numberOfTickMarks;
        long long renderedSlotCount = (long long)fmin((double)slotCount,
            fmax(1.0, floor(bounds.size.width / 3.0)));
        CGFloat gap = renderedSlotCount > 1 ? 2.0 : 0.0;
        CGFloat slotWidth = fmax(0.0, (bounds.size.width -
            gap * (CGFloat)(renderedSlotCount - 1)) /
            (CGFloat)renderedSlotCount);
        for (long long index = 0; index < renderedSlotCount; index++) {
            long long sourceIndex = renderedSlotCount == slotCount ? index :
                (long long)(((long double)(index + 1) * slotCount) /
                            renderedSlotCount) - 1;
            double slotFraction = (double)(sourceIndex + 1) / (double)slotCount;
            double slotValue = state->minimum * (1.0 - slotFraction) +
                               state->maximum * slotFraction;
            NSColor *slotColor = PearsLevelColorForValue(state, slotValue);
            if (slotFraction > PearsLevelFraction(state))
                slotColor = [NSColor controlBackgroundColor];
            [slotColor setFill];
            NSRect slot = NSMakeRect(bounds.origin.x +
                (CGFloat)index * (slotWidth + gap), fill.origin.y,
                slotWidth, fill.size.height);
            NSRectFill(slot);
        }
    } else {
        NSRectFill(fill);
    }
    if (state->numberOfTickMarks > 0 && bounds.size.width > 0.0) {
        long long tickCount = (long long)fmin(
            (double)state->numberOfTickMarks,
            fmax(1.0, floor(bounds.size.width)));
        for (long long renderedIndex = 0; renderedIndex < tickCount;
             renderedIndex++) {
            long long index = tickCount == state->numberOfTickMarks ?
                renderedIndex : tickCount == 1 ? 0 :
                (long long)(((long double)renderedIndex *
                             (state->numberOfTickMarks - 1)) /
                            (tickCount - 1));
            double fraction = state->numberOfTickMarks == 1 ? 0.5 :
                (double)index / (double)(state->numberOfTickMarks - 1);
            double x = bounds.origin.x + fraction * bounds.size.width;
            BOOL major = state->numberOfMajorTickMarks > 0 &&
                (state->numberOfMajorTickMarks == 1 ? index == 0 :
                 state->numberOfTickMarks == 1 ||
                 (double)index * (double)(state->numberOfMajorTickMarks - 1) /
                    (double)(state->numberOfTickMarks - 1) ==
                 floor((double)index * (double)(state->numberOfMajorTickMarks - 1) /
                    (double)(state->numberOfTickMarks - 1)));
            double tickHeight = major ? 3.0 : 2.0;
            NSRect tick = NSMakeRect(x, state->tickMarkPosition == NSTickMarkPositionAbove ?
                bounds.origin.y : bounds.origin.y + bounds.size.height - tickHeight,
                1.0, tickHeight);
            [[NSColor controlTextColor] setFill];
            NSRectFill(tick);
        }
    }
    CGContextRestoreGState(context);
}

- (void)mouseDown:(id)event
{
    (void)event;
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (!state->editable || !self.isEnabled) return;
    NSPoint (*locationInWindow)(id, SEL) =
        (NSPoint (*)(id, SEL))objc_msgSend;
    NSPoint point = [self convertPoint:locationInWindow(
        event, sel_registerName("locationInWindow")) fromView:nil];
    NSRect bounds = self.bounds;
    double fraction = bounds.size.width > 0.0 ? (point.x - bounds.origin.x) / bounds.size.width : 0.0;
    fraction = fmax(0.0, fmin(1.0, fraction));
    if (state->numberOfTickMarks > 1)
        fraction = floor(fraction * (double)(state->numberOfTickMarks - 1) + 0.5) /
                   (double)(state->numberOfTickMarks - 1);
    [self setDoubleValue:state->minimum * (1.0 - fraction) + state->maximum * fraction];
    (void)[self sendAction:self.action to:self.target];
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
    NSLevelIndicatorState *state = PearsLevelState(self);
    if (state->editable == (editable != 0)) return;
    state->editable = editable != 0;
    [self updateCell:((id (*)(id, SEL))objc_msgSend)(
        self, sel_registerName("cell"))];
    [self setNeedsDisplay:YES];
}

- (NSString *)accessibilityLabel { return @"Level Indicator"; }
- (id)accessibilityValue { return @(PearsLevelState(self)->current); }
- (id)accessibilityMinValue { return @(self.minValue); }
- (id)accessibilityMaxValue { return @(self.maxValue); }
- (id)accessibilityWarningValue { return @(self.warningValue); }
- (id)accessibilityCriticalValue { return @(self.criticalValue); }
- (signed char)accessibilityIsValueAttributeSettable { return self.isEditable; }
- (void)accessibilitySetValueAttribute:(id)value
{
    if (!self.isEditable || ![value respondsToSelector:@selector(doubleValue)]) return;
    [self setDoubleValue:[value doubleValue]];
}

- (void)updateCell:(id)cell
{
    if (cell == nil) return;
    PearsSyncLevelIndicatorCell(self, cell);
}

@end
