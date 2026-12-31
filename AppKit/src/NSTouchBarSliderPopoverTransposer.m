// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBarSliderPopoverTransposer.h>
#import <AppKit/NSSlider.h>
#import <AppKit/NSTouch.h>

@implementation NSTouchBarSliderPopoverTransposer
- (instancetype)initWithDestinationSlider:(NSSlider *)slider {
    if ((self = [super init])) self.slider = slider;
    return self;
}
- (instancetype)initWithSourceFrame:(NSRect)sourceFrame destinationContentView:(id)view frame:(NSRect)destinationFrame {
    if ((self = [super initWithSourceFrame:sourceFrame destinationContentView:view frame:destinationFrame]))
        _slider = [view isKindOfClass:[NSSlider class]] ? view : nil;
    return self;
}
- (NSSlider *)slider { return _slider; }
- (void)setSlider:(NSSlider *)value { _slider = value; }
- (long long)continuationBehavior { return _continuationBehavior; }
- (void)setContinuationBehavior:(long long)value { _continuationBehavior = value; }
- (double)continuationTimeout { return _continuationTimeout; }
- (void)setContinuationTimeout:(double)value { _continuationTimeout = value < 0 ? 0 : value; }
- (double)minimumRequiredDistance { return 0; }
- (void)beginTransposingWithTouch:(id)touch {
    _initialDoubleValue = self.slider.doubleValue;
    _touchMoved = 0;
    [super beginTransposingWithTouch:touch];
}
- (void)transposeTouch:(id)touch {
    if (self.slider == nil || ![touch respondsToSelector:@selector(locationInView:)]) return;
    NSPoint point = [touch locationInView:nil];
    double delta = point.x - self.initialXLocation;
    if (delta != 0) _touchMoved = 1;
    double value = _initialDoubleValue + delta * (self.slider.maxValue - self.slider.minValue) /
        (self.slider.frame.size.width > 0 ? self.slider.frame.size.width : 1);
    self.slider.doubleValue = fmax(self.slider.minValue, fmin(self.slider.maxValue, value));
}
- (signed char)touchEnded:(id)touch withEvent:(id)event { return [super touchEnded:touch withEvent:event]; }
- (void)touchCancelled:(id)touch withEvent:(id)event {
    if (!_touchMoved && self.slider != nil) self.slider.doubleValue = _initialDoubleValue;
    [super touchCancelled:touch withEvent:event];
}
- (void)_continuationTimeoutFired:(id)sender { (void)sender; _continuationTimer = nil; }
@end
