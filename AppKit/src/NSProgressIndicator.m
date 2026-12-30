// SPDX-License-Identifier: MIT
#import <AppKit/NSProgressIndicator.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSGraphicsContext.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <Foundation/NSProgress.h>
#import <Foundation/NSKeyValueObserving.h>
#import <Foundation/NSRunLoop.h>
#import <Foundation/NSTimer.h>

#import <math.h>
#import <objc/runtime.h>

static char NSProgressIndicatorTimerKey;
static char NSProgressIndicatorPhaseKey;
static char NSProgressIndicatorControlSizeKey;
static char NSProgressIndicatorRoundColorKey;
static char NSProgressIndicatorStyleKey;
static char NSProgressIndicatorObservedProgressContext;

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

static void NSProgressIndicatorUpdateObservedProgress(
    NSProgressIndicator *indicator)
{
    NSProgress *progress = indicator.observedProgress;
    if (progress == nil)
        return;

    double fraction = progress.fractionCompleted;
    if (!isfinite(fraction))
        fraction = 0.0;
    fraction = fmin(1.0, fmax(0.0, fraction));

    indicator.indeterminate = progress.indeterminate;
    indicator.minValue = 0.0;
    indicator.maxValue = 100.0;
    indicator.doubleValue = fraction * 100.0;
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
    [NSProgressIndicatorTimer(self) invalidate];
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
    return self.style == NSProgressIndicatorSpinningStyle;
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
        NSTimer *timer = NSProgressIndicatorTimer(self);
        [timer invalidate];
        NSProgressIndicatorSetTimer(self, nil);
        _progressIndicatorFlags.isSpinning = 0;
        _progressIndicatorFlags.isHidden = _progressIndicatorFlags.hideWhenStopped;
    }
    [self setNeedsDisplay:YES];
}

- (BOOL)isDisplayedWhenStopped
{
    return !_progressIndicatorFlags.hideWhenStopped;
}

- (void)setDisplayedWhenStopped:(BOOL)displayed
{
    _progressIndicatorFlags.hideWhenStopped = !displayed;
    if (!NSProgressIndicatorTimer(self))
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
    if (NSProgressIndicatorTimer(self) == nil)
        NSProgressIndicatorScheduleTimer(self);
    [self setNeedsDisplay:YES];
}

- (void)stopAnimation:(id)sender
{
    (void)sender;
    NSTimer *timer = NSProgressIndicatorTimer(self);
    [timer invalidate];
    NSProgressIndicatorSetTimer(self, nil);
    _progressIndicatorFlags.isSpinning = 0;
    _progressIndicatorFlags.isHidden = _progressIndicatorFlags.hideWhenStopped;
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
    if (timer && timer.isValid) {
        [timer invalidate];
        NSProgressIndicatorSetTimer(self, nil);
        NSProgressIndicatorScheduleTimer(self);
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
    objc_setAssociatedObject(self, &NSProgressIndicatorControlSizeKey,
                             @(size), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    [self setNeedsDisplay:YES];
}

- (BOOL)usesThreadedAnimation { return NO; }
- (void)setUsesThreadedAnimation:(BOOL)enabled
{
    (void)enabled;
    // TODO: Match Tahoe's threaded-animation preference and scheduling.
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
    if (progress == nil)
        return;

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
- (void)setFont:(NSFont *)font { _font = font; }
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

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    if (_progressIndicatorFlags.isHidden)
        return;

    NSRect bounds = self.bounds;
    if (NSWidth(bounds) <= 0.0 || NSHeight(bounds) <= 0.0)
        return;

    NSRect track = bounds;
    if (_progressIndicatorFlags.isBezeled) {
        [[NSColor grayColor] setStroke];
        NSFrameRect(bounds);
        double inset = fmin(1.0, fmin(NSWidth(bounds) / 4.0,
                                      NSHeight(bounds) / 4.0));
        track.origin.x += inset;
        track.origin.y += inset;
        track.size.width -= inset * 2.0;
        track.size.height -= inset * 2.0;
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
    /* Use extended precision so a valid finite range such as
     * [-DBL_MAX, DBL_MAX] does not overflow while computing its fraction. */
    long double span = (long double)_maximum - (long double)_minimum;
    long double offset = (long double)_value - (long double)_minimum;
    double fraction = span > 0.0L ? (double)(offset / span) : 0.0;
    fraction = fmin(1.0, fmax(0.0, fraction));
    if (fraction <= 0.0)
        return;

    NSRect filled = track;
    filled.size.width *= fraction;
    NSColor *fillColor = self.roundDeterminateColor ?: [NSColor selectedControlColor];
    [fillColor setFill];
    NSRectFill(filled);
}

@end
