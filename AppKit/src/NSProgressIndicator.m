// SPDX-License-Identifier: MIT
#import <AppKit/NSProgressIndicator.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <AppKit/NSAccessibility.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSProgress.h>
#import <Foundation/NSKeyValueObserving.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSTimer.h>
#import <dispatch/dispatch.h>

#import <math.h>
#import <stdint.h>
#import <objc/runtime.h>

static char NSProgressIndicatorTimerKey;
static char NSProgressIndicatorPhaseKey;
static char NSProgressIndicatorControlSizeKey;
static char NSProgressIndicatorRoundColorKey;
static char NSProgressIndicatorStyleKey;
static char NSProgressIndicatorThreadedAnimationKey;
static char NSProgressIndicatorDispatchTimerKey;
static char NSProgressIndicatorObservedProgressContext;
static char NSProgressIndicatorObservedProgressGuardKey;

static NSTimer *NSProgressIndicatorTimer(NSProgressIndicator *indicator)
{
    return objc_getAssociatedObject(indicator, &NSProgressIndicatorTimerKey);
}

static void NSProgressIndicatorSetTimer(NSProgressIndicator *indicator,
                                        NSTimer *timer)
{
    objc_setAssociatedObject(indicator, &NSProgressIndicatorTimerKey, timer,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static dispatch_source_t NSProgressIndicatorDispatchTimer(
    NSProgressIndicator *indicator)
{
    return objc_getAssociatedObject(indicator,
                                    &NSProgressIndicatorDispatchTimerKey);
}

static void NSProgressIndicatorSetDispatchTimer(NSProgressIndicator *indicator,
                                                dispatch_source_t timer)
{
    objc_setAssociatedObject(indicator, &NSProgressIndicatorDispatchTimerKey,
                             timer, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

static BOOL NSProgressIndicatorUsesThreadedAnimation(
    NSProgressIndicator *indicator)
{
    return [objc_getAssociatedObject(
        indicator, &NSProgressIndicatorThreadedAnimationKey) boolValue];
}

static void NSProgressIndicatorCancelScheduler(NSProgressIndicator *indicator)
{
    [NSProgressIndicatorTimer(indicator) invalidate];
    NSProgressIndicatorSetTimer(indicator, nil);
    dispatch_source_t source = NSProgressIndicatorDispatchTimer(indicator);
    if (source != nil)
        dispatch_source_cancel(source);
    NSProgressIndicatorSetDispatchTimer(indicator, nil);
}

static double NSProgressIndicatorPhase(NSProgressIndicator *indicator)
{
    NSNumber *phase = objc_getAssociatedObject(indicator,
                                               &NSProgressIndicatorPhaseKey);
    return phase == nil ? 0.0 : phase.doubleValue;
}

/* Keep timer creation bounded even when callers request sub-nanosecond ticks.
 * The public delay remains the caller's value; this floor only protects the
 * run loop from being flooded by an unusable animation cadence. */
static double NSProgressIndicatorTimerInterval(NSProgressIndicator *indicator)
{
    const double minimumInterval = 1.0 / 240.0;
    return fmax(indicator.animationDelay, minimumInterval);
}

static void NSProgressIndicatorScheduleTimer(NSProgressIndicator *indicator)
{
    __weak NSProgressIndicator *weakIndicator = indicator;
    NSTimer *timer = [NSTimer timerWithTimeInterval:
                          NSProgressIndicatorTimerInterval(indicator)
                                             repeats:YES
                                               block:^(NSTimer *firedTimer) {
        (void)firedTimer;
        [weakIndicator animate:nil];
    }];
    NSProgressIndicatorSetTimer(indicator, timer);
    [[NSRunLoop currentRunLoop] addTimer:timer forMode:NSRunLoopCommonModes];
}

static int64_t NSProgressIndicatorDispatchInterval(
    NSProgressIndicator *indicator)
{
    long double nanoseconds =
        (long double)NSProgressIndicatorTimerInterval(indicator) *
        (long double)NSEC_PER_SEC;
    if (nanoseconds >= (long double)INT64_MAX / 2.0L)
        return INT64_MAX / 2;
    return (int64_t)nanoseconds;
}

static void NSProgressIndicatorScheduleDispatchTimer(
    NSProgressIndicator *indicator)
{
    int64_t interval = NSProgressIndicatorDispatchInterval(indicator);
    dispatch_source_t source = dispatch_source_create(
        DISPATCH_SOURCE_TYPE_TIMER, 0, 0,
        dispatch_get_global_queue(QOS_CLASS_USER_INTERACTIVE, 0));
    if (source == nil)
        return;

    __weak NSProgressIndicator *weakIndicator = indicator;
    dispatch_source_set_event_handler(source, ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            NSProgressIndicator *currentIndicator = weakIndicator;
            if (currentIndicator != nil)
                [currentIndicator animate:nil];
        });
    });
    dispatch_source_set_timer(source, dispatch_time(DISPATCH_TIME_NOW, interval),
                              interval, interval / 10);
    NSProgressIndicatorSetDispatchTimer(indicator, source);
    dispatch_resume(source);
}

static void NSProgressIndicatorScheduleAnimation(NSProgressIndicator *indicator)
{
    if (NSProgressIndicatorUsesThreadedAnimation(indicator))
        NSProgressIndicatorScheduleDispatchTimer(indicator);
    else
        NSProgressIndicatorScheduleTimer(indicator);
}

static void NSProgressIndicatorUpdateObservedProgress(
    NSProgressIndicator *indicator)
{
    NSProgress *progress = indicator.observedProgress;
    if (progress == nil ||
        [objc_getAssociatedObject(
            indicator, &NSProgressIndicatorObservedProgressGuardKey) boolValue])
        return;

    objc_setAssociatedObject(indicator,
                             &NSProgressIndicatorObservedProgressGuardKey,
                             @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    double fraction = progress.fractionCompleted;
    if (!isfinite(fraction))
        fraction = 0.0;
    fraction = fmin(1.0, fmax(0.0, fraction));

    indicator.indeterminate = progress.indeterminate;
    indicator.minValue = 0.0;
    indicator.maxValue = 100.0;
    indicator.doubleValue = fraction * 100.0;
    objc_setAssociatedObject(indicator,
                             &NSProgressIndicatorObservedProgressGuardKey,
                             nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}

@implementation NSProgressIndicator

- (void)dealloc
{
    NSProgress *progress = _observedProgress;
    if (progress != nil) {
        [progress removeObserver:self
                      forKeyPath:@"fractionCompleted"
                         context:&NSProgressIndicatorObservedProgressContext];
        [progress removeObserver:self
                      forKeyPath:@"indeterminate"
                         context:&NSProgressIndicatorObservedProgressContext];
    }
    NSProgressIndicatorCancelScheduler(self);
}

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _minimum = 0.0;
        _maximum = 100.0;
        _value = 0.0;
        _animationDelay = 5.0 / 60.0;
        _progressIndicatorFlags.isHidden = 1;
        _progressIndicatorFlags.hideWhenStopped = 1;
        _progressIndicatorFlags.controlTint = 0;
        _progressIndicatorFlags.spinningTint = 0;
    }
    return self;
}

- (double)minValue { return _minimum; }
- (double)maxValue { return _maximum; }
- (double)doubleValue { return _value; }

- (void)setMinValue:(double)value
{
    if (!isfinite(value))
        return;
    _minimum = value;
    if (_maximum < _minimum)
        _maximum = _minimum;
    [self setDoubleValue:_value];
    [self setNeedsDisplay:YES];
}

- (void)setMaxValue:(double)value
{
    if (!isfinite(value))
        return;
    _maximum = value < _minimum ? _minimum : value;
    [self setDoubleValue:_value];
    [self setNeedsDisplay:YES];
}

- (void)setDoubleValue:(double)value
{
    if (!isfinite(value))
        return;
    double clamped = fmin(_maximum, fmax(_minimum, value));
    if (_value != clamped) {
        _value = clamped;
        [self setNeedsDisplay:YES];
    }
}

- (id)accessibilityRoleAttribute
{
    return self.isIndeterminate ? @"NSAccessibilityBusyIndicatorRole" :
                                  NSAccessibilityProgressIndicatorRole;
}

- (BOOL)accessibilityIsIgnored { return NO; }

- (id)accessibilityValueAttribute
{
    double span = self.maxValue - self.minValue;
    return self.isIndeterminate || span <= 0.0 ? nil :
        @((self.doubleValue - self.minValue) / span);
}

- (id)accessibilityValue
{
    return [self accessibilityValueAttribute];
}

- (id)accessibilityMinValueAttribute
{
    return @0.0;
}

- (id)accessibilityMaxValueAttribute
{
    return @1.0;
}

- (id)accessibilityOrientationAttribute
{
    return @"NSAccessibilityHorizontalOrientationValue";
}

- (id)accessibilityAttributeNames
{
    return @[@"AXRole", @"AXValue", @"AXMinValue", @"AXMaxValue",
             @"AXOrientation"];
}

- (BOOL)accessibilityIsValueAttributeSettable { return NO; }
- (BOOL)accessibilityIsMinValueAttributeSettable { return NO; }
- (BOOL)accessibilityIsMaxValueAttributeSettable { return NO; }
- (BOOL)accessibilityIsOrientationAttributeSettable { return NO; }

- (void)incrementBy:(double)delta
{
    if (!isfinite(delta) || delta == 0.0)
        return;
    if (delta > 0.0 && delta >= _maximum - _value) {
        [self setDoubleValue:_maximum];
        return;
    }
    if (delta < 0.0 && delta <= _minimum - _value) {
        [self setDoubleValue:_minimum];
        return;
    }
    [self setDoubleValue:_value + delta];
}

- (BOOL)isIndeterminate
{
    NSNumber *style = objc_getAssociatedObject(self,
                                               &NSProgressIndicatorStyleKey);
    return style != nil && style.unsignedLongLongValue ==
                               NSProgressIndicatorSpinningStyle;
}

- (void)setIndeterminate:(BOOL)indeterminate
{
    self.style = indeterminate ? NSProgressIndicatorSpinningStyle :
                                 NSProgressIndicatorBarStyle;
}

- (NSProgressIndicatorStyle)style
{
    NSNumber *style = objc_getAssociatedObject(self,
                                               &NSProgressIndicatorStyleKey);
    return style == nil ? NSProgressIndicatorBarStyle :
                          (NSProgressIndicatorStyle)style.integerValue;
}

- (void)setStyle:(NSProgressIndicatorStyle)style
{
    BOOL spinning = style == NSProgressIndicatorSpinningStyle;
    NSProgressIndicatorStyle normalized = spinning ?
        NSProgressIndicatorSpinningStyle : NSProgressIndicatorBarStyle;
    if (self.style == normalized)
        return;
    objc_setAssociatedObject(self, &NSProgressIndicatorStyleKey,
                             @(normalized), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (!spinning) {
        NSProgressIndicatorCancelScheduler(self);
        _progressIndicatorFlags.isSpinning = 0;
        _progressIndicatorFlags.isHidden = _progressIndicatorFlags.hideWhenStopped;
        objc_setAssociatedObject(self, &NSProgressIndicatorPhaseKey, @0.0,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else if (_progressIndicatorFlags.isSpinning) {
        _progressIndicatorFlags.isHidden = 0;
        if (NSProgressIndicatorTimer(self) == nil &&
            NSProgressIndicatorDispatchTimer(self) == nil)
            NSProgressIndicatorScheduleAnimation(self);
    }
    [self setNeedsDisplay:YES];
}

- (BOOL)isDisplayedWhenStopped
{
    return !_progressIndicatorFlags.hideWhenStopped;
}

- (BOOL)_isAnimating
{
    return _progressIndicatorFlags.isSpinning && self.isIndeterminate;
}

- (BOOL)_isEffectivelyHidden
{
    return _progressIndicatorFlags.isHidden;
}

- (void)setDisplayedWhenStopped:(BOOL)displayed
{
    _progressIndicatorFlags.hideWhenStopped = !displayed;
    if (![self _isAnimating])
        _progressIndicatorFlags.isHidden = !displayed;
    [self setNeedsDisplay:YES];
}

- (void)startAnimation:(id)sender
{
    (void)sender;
    if (!self.isIndeterminate || _progressIndicatorFlags.isSpinning)
        return;
    _progressIndicatorFlags.isSpinning = 1;
    _progressIndicatorFlags.isHidden = 0;
    objc_setAssociatedObject(self, &NSProgressIndicatorPhaseKey, @0.0,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (NSProgressIndicatorTimer(self) == nil &&
        NSProgressIndicatorDispatchTimer(self) == nil)
        NSProgressIndicatorScheduleAnimation(self);
    [self setNeedsDisplay:YES];
}

- (void)stopAnimation:(id)sender
{
    (void)sender;
    NSProgressIndicatorCancelScheduler(self);
    _progressIndicatorFlags.isSpinning = 0;
    _progressIndicatorFlags.isHidden = _progressIndicatorFlags.hideWhenStopped;
    objc_setAssociatedObject(self, &NSProgressIndicatorPhaseKey, @0.0,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (void)animate:(id)sender
{
    (void)sender;
    if (!_progressIndicatorFlags.isSpinning || !self.isIndeterminate ||
        _progressIndicatorFlags.isHidden)
        return;
    double phase = fmod(NSProgressIndicatorPhase(self) + 1.0, 12.0);
    objc_setAssociatedObject(self, &NSProgressIndicatorPhaseKey,
                             @(phase), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (double)animationDelay { return _animationDelay; }

- (void)setAnimationDelay:(double)delay
{
    if (!isfinite(delay) || delay < 0.0)
        return;
    _animationDelay = delay;
    NSTimer *timer = NSProgressIndicatorTimer(self);
    dispatch_source_t source = NSProgressIndicatorDispatchTimer(self);
    if ((timer != nil && timer.isValid) || source != nil) {
        NSProgressIndicatorCancelScheduler(self);
        if (_progressIndicatorFlags.isSpinning)
            NSProgressIndicatorScheduleAnimation(self);
    }
}

- (BOOL)isBezeled { return _progressIndicatorFlags.isBezeled; }

- (void)setBezeled:(BOOL)bezeled
{
    if (_progressIndicatorFlags.isBezeled == bezeled)
        return;
    _progressIndicatorFlags.isBezeled = bezeled;
    [self setNeedsDisplay:YES];
}

- (unsigned long long)controlTint
{
    return _progressIndicatorFlags.controlTint;
}

- (void)setControlTint:(unsigned long long)tint
{
    _progressIndicatorFlags.controlTint = (unsigned int)(tint & 7);
    [self setNeedsDisplay:YES];
}

- (long long)spinningTint { return _progressIndicatorFlags.spinningTint; }

- (void)setSpinningTint:(long long)tint
{
    _progressIndicatorFlags.spinningTint = (unsigned int)(tint & 3);
    [self setNeedsDisplay:YES];
}

- (unsigned long long)controlSize
{
    NSNumber *size = objc_getAssociatedObject(self,
                                              &NSProgressIndicatorControlSizeKey);
    return size == nil ? 0 : size.unsignedLongLongValue;
}

- (void)setControlSize:(unsigned long long)size
{
    if (self.controlSize == size)
        return;
    objc_setAssociatedObject(self, &NSProgressIndicatorControlSizeKey,
                             @(size), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self invalidateIntrinsicContentSize];
    [self setNeedsDisplay:YES];
}

- (BOOL)usesThreadedAnimation
{
    return NSProgressIndicatorUsesThreadedAnimation(self);
}
- (void)setUsesThreadedAnimation:(BOOL)enabled
{
    BOOL oldValue = self.usesThreadedAnimation;
    if (oldValue == enabled)
        return;
    objc_setAssociatedObject(self, &NSProgressIndicatorThreadedAnimationKey,
                             @(enabled), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    if (_progressIndicatorFlags.isSpinning) {
        NSProgressIndicatorCancelScheduler(self);
        NSProgressIndicatorScheduleAnimation(self);
    }
}

- (NSProgress *)observedProgress { return _observedProgress; }
- (void)setObservedProgress:(NSProgress *)progress
{
    if (_observedProgress == progress)
        return;

    NSProgress *previousProgress = _observedProgress;
    if (previousProgress != nil) {
        [previousProgress removeObserver:self
                              forKeyPath:@"fractionCompleted"
                                 context:&NSProgressIndicatorObservedProgressContext];
        [previousProgress removeObserver:self
                              forKeyPath:@"indeterminate"
                                 context:&NSProgressIndicatorObservedProgressContext];
    }

    _observedProgress = progress;
    if (progress == nil) {
        [self setNeedsDisplay:YES];
        return;
    }

    /* Tahoe's update-state path reads indeterminate before fractionCompleted,
     * then resets the displayed range to 0...100 and applies the fraction.
     * Register without initial KVO delivery so this ordered snapshot is the
     * only update performed during attachment. */
    [progress addObserver:self
               forKeyPath:@"fractionCompleted"
                  options:NSKeyValueObservingOptionNew
                  context:&NSProgressIndicatorObservedProgressContext];
    [progress addObserver:self
               forKeyPath:@"indeterminate"
                  options:NSKeyValueObservingOptionNew
                  context:&NSProgressIndicatorObservedProgressContext];
    NSProgressIndicatorUpdateObservedProgress(self);
}

- (void)observeValueForKeyPath:(NSString *)keyPath
                      ofObject:(id)object
                        change:(NSDictionary *)change
                       context:(void *)context
{
    (void)change;
    if (context == &NSProgressIndicatorObservedProgressContext &&
        object == _observedProgress &&
        ([keyPath isEqualToString:@"fractionCompleted"] ||
         [keyPath isEqualToString:@"indeterminate"])) {
        NSProgressIndicatorUpdateObservedProgress(self);
        return;
    }
    [super observeValueForKeyPath:keyPath
                         ofObject:object
                           change:change
                          context:context];
}

- (NSFont *)font { return _font; }
- (void)setFont:(NSFont *)font
{
    if (_font == font)
        return;
    _font = font;
    [self invalidateIntrinsicContentSize];
    [self setNeedsDisplay:YES];
}

- (void)viewDidChangeEffectiveAppearance
{
    [super viewDidChangeEffectiveAppearance];
    [self setNeedsDisplay:YES];
}

- (NSSize)intrinsicContentSize
{
    /* Keep the width flexible like Tahoe's provider-backed indicator, while
     * supplying a natural control-size-dependent height for layout. */
    double height = self.isIndeterminate ? 16.0 :
                    self.controlSize == 1 ? 10.0 :
                    self.controlSize == 2 ? 8.0 :
                    self.controlSize == 3 ? 16.0 : 12.0;
    return NSMakeSize(-1.0, height);
}

- (NSPoint)_baselineOffsetsAtSize:(NSSize)size
{
    (void)size;
    /* Without a font/provider baseline, center text against the control box. */
    return NSMakePoint(0.0, 0.0);
}

- (NSColor *)roundDeterminateColor
{
    return objc_getAssociatedObject(self, &NSProgressIndicatorRoundColorKey);
}

- (void)setRoundDeterminateColor:(NSColor *)color
{
    objc_setAssociatedObject(self, &NSProgressIndicatorRoundColorKey, color,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (NSRect)_trackRect
{
    NSRect track = self.bounds;
    double inset = _progressIndicatorFlags.isBezeled ? 1.0 : 0.0;
    if (inset > 0.0) {
        inset = fmin(inset, fmin(NSWidth(track) / 2.0,
                                NSHeight(track) / 2.0));
        track.origin.x += inset;
        track.origin.y += inset;
        track.size.width = fmax(0.0, track.size.width - inset * 2.0);
        track.size.height = fmax(0.0, track.size.height - inset * 2.0);
    }

    /* Tahoe's legacy provider selects compact/regular/large metrics from the
     * control size. Keep horizontal bars centered in short control frames. */
    double thicknessScale = self.controlSize == 1 ? 0.8 :
                            self.controlSize == 2 ? 0.65 :
                            self.controlSize == 3 ? 1.1 : 1.0;
    double naturalThickness = self.controlSize == 1 ? 10.0 :
                              self.controlSize == 2 ? 8.0 :
                              self.controlSize == 3 ? 16.0 : 12.0;
    double thickness = fmin(NSHeight(track), naturalThickness * thicknessScale);
    if (thickness < NSHeight(track)) {
        track.origin.y += (NSHeight(track) - thickness) * 0.5;
        track.size.height = thickness;
    }
    return track;
}

- (NSRect)_barRect
{
    NSRect bar = [self _trackRect];
    long double span = (long double)_maximum - (long double)_minimum;
    long double offset = (long double)_value - (long double)_minimum;
    double fraction = span > 0.0L ? (double)(offset / span) : 0.0;
    fraction = fmin(1.0, fmax(0.0, fraction));
    bar.size.width *= fraction;
    return bar;
}

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    if (_progressIndicatorFlags.isHidden)
        return;

    NSRect bounds = self.bounds;
    if (NSWidth(bounds) <= 0.0 || NSHeight(bounds) <= 0.0)
        return;

    NSRect track = [self _trackRect];
    if (_progressIndicatorFlags.isBezeled) {
        [[NSColor grayColor] setStroke];
        NSFrameRect(bounds);
    }

    if (self.isIndeterminate) {
        NSGraphicsContext *graphics = [NSGraphicsContext currentContext];
        CGContextRef context = graphics.CGContext;
        if (context == NULL)
            return;
        double sizeScale = self.controlSize == 1 ? 0.8 :
                           self.controlSize == 2 ? 0.65 :
                           self.controlSize == 3 ? 1.1 : 1.0;
        double side = fmin(NSWidth(track), NSHeight(track)) * sizeScale;
        double radius = fmax(0.0, side * 0.40);
        double centerX = NSMinX(track) + NSWidth(track) * 0.5;
        double centerY = NSMinY(track) + NSHeight(track) * 0.5;
        double lineWidth = fmax(1.0, side * 0.075);
        double phase = NSProgressIndicatorPhase(self);
        double tintScale = _progressIndicatorFlags.spinningTint == 0 ? 1.0 : 0.78;
        CGContextSetLineWidth(context, lineWidth);
        for (unsigned int index = 0; index < 12; index++) {
            double angle = ((double)index - phase) * (M_PI / 6.0);
            double intensity = 0.20 + 0.80 *
                (double)((index + 12 - (unsigned int)phase) % 12) / 11.0;
            intensity *= tintScale;
            CGContextSetRGBStrokeColor(context, 0.20, 0.35, 0.58, intensity);
            CGContextMoveToPoint(context,
                                 centerX + cos(angle) * radius * 0.58,
                                 centerY + sin(angle) * radius * 0.58);
            CGContextAddLineToPoint(context,
                                    centerX + cos(angle) * radius,
                                    centerY + sin(angle) * radius);
            CGContextStrokePath(context);
        }
        return;
    }

    [[NSColor controlBackgroundColor] setFill];
    NSRectFill(track);
    NSRect filled = [self _barRect];
    if (NSWidth(filled) <= 0.0)
        return;

    NSColor *fillColor = self.roundDeterminateColor;
    if (fillColor == nil)
        fillColor = [NSColor selectedControlColor];
    [fillColor setFill];
    NSRectFill(filled);
}

@end
