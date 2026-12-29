// SPDX-License-Identifier: MIT
#import <AppKit/NSProgressIndicator.h>

#import <math.h>

@implementation NSProgressIndicator

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _minimum = 0.0;
        _maximum = 100.0;
        _value = 0.0;
        _animationDelay = 5.0 / 60.0;
        _progressIndicatorFlags.isHidden = 1;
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
}

- (void)setMaxValue:(double)value
{
    if (!isfinite(value))
        return;
    _maximum = value < _minimum ? _minimum : value;
    [self setDoubleValue:_value];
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
    if (isfinite(delta))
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
    return _progressIndicatorFlags.isSpinning ?
        NSProgressIndicatorSpinningStyle : NSProgressIndicatorBarStyle;
}

- (void)setStyle:(NSProgressIndicatorStyle)style
{
    _progressIndicatorFlags.isSpinning =
        style == NSProgressIndicatorSpinningStyle;
    [self setNeedsDisplay:YES];
}

- (BOOL)isDisplayedWhenStopped
{
    return !_progressIndicatorFlags.isHidden;
}

- (void)setDisplayedWhenStopped:(BOOL)displayed
{
    _progressIndicatorFlags.isHidden = !displayed;
    [self setNeedsDisplay:YES];
}

- (void)startAnimation:(id)sender
{
    (void)sender;
    _progressIndicatorFlags.isSpinning = 1;
    [self setNeedsDisplay:YES];
    // TODO: Implement Tahoe-compatible timer/layer animation lifecycle.
}

- (void)stopAnimation:(id)sender
{
    (void)sender;
    _progressIndicatorFlags.isSpinning = 0;
    [self setNeedsDisplay:YES];
}

- (void)animate:(id)sender
{
    (void)sender;
    if (_progressIndicatorFlags.isSpinning)
        [self setNeedsDisplay:YES];
    // TODO: Advance an actual indeterminate animation phase.
}

- (double)animationDelay { return _animationDelay; }

- (void)setAnimationDelay:(double)delay
{
    if (isfinite(delay) && delay >= 0.0)
        _animationDelay = delay;
}

- (BOOL)isBezeled { return _progressIndicatorFlags.isBezeled; }

- (void)setBezeled:(BOOL)bezeled
{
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

- (unsigned long long)controlSize { return 0; }
- (void)setControlSize:(unsigned long long)size
{
    (void)size;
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
    _observedProgress = progress;
    // TODO: Observe NSProgress fractionCompleted and synchronize state.
}

- (NSFont *)font { return _font; }
- (void)setFont:(NSFont *)font { _font = font; }
- (NSColor *)roundDeterminateColor { return nil; }
- (void)setRoundDeterminateColor:(NSColor *)color { (void)color; }

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    // TODO: Render bar, bezel, and spinning variants through the AppKit context.
}

@end
