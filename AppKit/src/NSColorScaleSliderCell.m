// SPDX-License-Identifier: MIT
#import <AppKit/NSColorScaleSlider.h>
#import <AppKit/NSColor.h>
#import <AppKit/NSView.h>
#import <AppKit/NSGraphics.h>
#import <math.h>

@implementation NSSliderCell
- (void)drawBarInside:(NSRect)rect flipped:(BOOL)flipped
{
    // TODO: Use Tahoe's slider provider track rendering when that provider is available.
    (void)flipped;
    [[NSColor grayColor] setFill];
    NSRectFill(rect);
}
- (NSRect)knobRectFlipped:(BOOL)flipped
{
    (void)flipped;
    NSView *control = (NSView *)self.controlView;
    NSRect controlBounds = control != nil ? control.bounds : NSZeroRect;
    double fraction = _maxValue > _minValue
        ? (_value - _minValue) / (_maxValue - _minValue) : 0.0;
    fraction = fmin(1.0, fmax(0.0, fraction));
    double diameter = fmin(14.0, fmin(controlBounds.size.width,
                                      controlBounds.size.height));
    return NSMakeRect(controlBounds.origin.x + fraction *
        fmax(0.0, controlBounds.size.width - diameter),
        controlBounds.origin.y + (controlBounds.size.height - diameter) * 0.5,
        diameter, diameter);
}
- (NSRect)rectOfTickMarkAtIndex:(NSInteger)index
{
    NSView *control = (NSView *)self.controlView;
    NSRect bounds = control != nil ? control.bounds : NSZeroRect;
    if (index < 0 || index >= _numberOfTickMarks || _numberOfTickMarks < 2 ||
        NSWidth(bounds) <= 0.0 || NSHeight(bounds) <= 0.0)
        return NSZeroRect;
    NSRect knob = [self knobRectFlipped:control.isFlipped];
    double usable = fmax(0.0, NSWidth(bounds) - NSWidth(knob));
    double position = NSMinX(bounds) + NSWidth(knob) * 0.5 +
        usable * (double)index / (double)(_numberOfTickMarks - 1);
    double tickHeight = fmin(3.0, NSHeight(bounds) * 0.2);
    double y = _scFlags.tickMarkPosition ? NSMinY(bounds) :
               NSMaxY(bounds) - tickHeight;
    return NSMakeRect(position - 0.5, y, 1.0, tickHeight);
}
- (void)drawTickMarks
{
    for (NSInteger index = 0; index < _numberOfTickMarks; index++) {
        [[NSColor grayColor] setFill];
        NSRectFill([self rectOfTickMarkAtIndex:index]);
    }
}
- (BOOL)isOpaque { return NO; }
@end

@implementation NSColorScaleSliderCell
- (BOOL)flippedHorizontally { return _flippedHorizontally != 0; }
- (void)setFlippedHorizontally:(BOOL)value
{
    _flippedHorizontally = value != NO;
    [self.controlView setNeedsDisplay:YES];
}
- (void)setColor:(NSColor *)color
{
    _scaleColor = color;
    _scaleBitmapValid = 0;
    [self.controlView setNeedsDisplay:YES];
}
- (void)setDrawsTrackAsColorScaleType:(NSInteger)type
{
    _scaleType = type;
    _scaleBitmapValid = 0;
    [self.controlView setNeedsDisplay:YES];
}
- (BOOL)isOpaque { return NO; }
- (NSRect)knobRectFlipped:(BOOL)flipped
{
    return [super knobRectFlipped:flipped];
}
- (NSRect)rectOfTickMarkAtIndex:(NSInteger)index
{
    NSRect tick = [super rectOfTickMarkAtIndex:index];
    NSView *control = (NSView *)self.controlView;
    if (_flippedHorizontally && control != nil)
        tick.origin.x = NSMinX(control.bounds) + NSWidth(control.bounds) -
                        (tick.origin.x - NSMinX(control.bounds)) - NSWidth(tick);
    return tick;
}
- (void)drawTickMarks { [super drawTickMarks]; }
- (void)drawBarInside:(NSRect)inside flipped:(BOOL)flipped
{
    if (_scaleType != 0) {
        const NSUInteger segments = 48;
        double width = inside.size.width / (double)segments;
        for (NSUInteger index = 0; index < segments; index++) {
            double fraction = (double)index / (double)(segments - 1);
            if (_flippedHorizontally || flipped) fraction = 1.0 - fraction;
            NSColor *color;
            if (_scaleType == 1)
                color = [NSColor colorWithCalibratedHue:fraction saturation:1
                                             brightness:1 alpha:1];
            else if (_scaleType == 2)
                color = [NSColor colorWithCalibratedRed:fraction green:fraction
                                                    blue:fraction alpha:1];
            else
                color = _scaleColor ?: [NSColor grayColor];
            [color setFill];
            NSRectFill(NSMakeRect(inside.origin.x + width * (double)index,
                                  inside.origin.y, width + 0.5, inside.size.height));
        }
        return;
    }
    [super drawBarInside:inside flipped:flipped];
}
@end
